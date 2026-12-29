# One-click Cloudflare Pages build script for GXTRO Vocallow
# Outputs ready-to-upload folder at: dist_site/
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$DistDir = Join-Path $RepoRoot 'dist_site'
$AppWebBuild = Join-Path $RepoRoot 'app\build\web'
$SiteDir = Join-Path $RepoRoot 'site'

Write-Host '[1/4] Exporting latest gsat_vocab_web.json from SQLite...'
Set-Location $RepoRoot
python tools\vocab_etl\export_web_json.py
if ($LASTEXITCODE -ne 0) { throw 'export_web_json.py failed' }

Write-Host '[2/4] Building Flutter Web release with --base-href /app/...'
if (-not (Test-Path 'V:\')) {
  subst V: $RepoRoot
}
Set-Location 'V:\app'
C:\src\flutter\bin\flutter.bat build web --release --base-href "/app/"
if ($LASTEXITCODE -ne 0) { throw 'flutter build web failed' }

Write-Host '[3/4] Assembling Cloudflare Pages bundle in dist_site/...'
Set-Location $RepoRoot
if (Test-Path $DistDir) {
  Remove-Item $DistDir -Recurse -Force
}
New-Item -ItemType Directory -Path (Join-Path $DistDir 'app') -Force | Out-Null

# Copy landing page, privacy policy, and Cloudflare Pages _headers / _redirects
Copy-Item -Path (Join-Path $SiteDir '*') -Destination $DistDir -Recurse -Force
$WellKnownSrc = Join-Path $SiteDir '.well-known'
if (Test-Path $WellKnownSrc) {
  Copy-Item -Path $WellKnownSrc -Destination (Join-Path $DistDir '.well-known') -Recurse -Force
}

# Copy Flutter web build into dist_site/app/
Copy-Item -Path (Join-Path $AppWebBuild '*') -Destination (Join-Path $DistDir 'app') -Recurse -Force

# Remove unused native SQLite seed from Web bundle (saves ~3.3 MB)
$UnusedSqlite = Join-Path $DistDir 'app\assets\assets\db\gsat_vocab_seed.sqlite'
if (Test-Path $UnusedSqlite) {
  Remove-Item $UnusedSqlite -Force
  Write-Host '  Removed unused gsat_vocab_seed.sqlite from Web bundle.'
}

Write-Host '[4/4] Verifying Cloudflare Pages 25 MB per-file limit...'
$OverLimit = Get-ChildItem -Path $DistDir -Recurse -File | Where-Object { $_.Length -gt 25MB }
if ($OverLimit) {
  $OverLimit | ForEach-Object { Write-Error "File exceeds 25 MB limit: $($_.FullName) ($([math]::Round($_.Length/1MB,2)) MB)" }
  exit 1
}

$Largest = Get-ChildItem -Path $DistDir -Recurse -File | Sort-Object Length -Descending | Select-Object -First 3
Write-Host 'Build complete! Ready to upload dist_site/ to Cloudflare Pages.'
Write-Host 'Largest files in dist_site/:'
$Largest | ForEach-Object {
  Write-Host ("  - {0}: {1} MB" -f $_.Name, [math]::Round($_.Length / 1MB, 2))
}
