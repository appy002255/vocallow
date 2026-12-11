param(
    [Parameter(Mandatory = $false)]
    [string]$Version = "",

    [Parameter(Mandatory = $false)]
    [int]$BuildNumber = 0,

    [Parameter(Mandatory = $false)]
    [string]$ReleaseSummary = "Android Edge-to-Edge 底部無白條修正、輕柔壓紋水彩啟動畫面、純向量圓角星星、題庫歸檔與 10 年學測真題、WordNet 詞幹樹狀拆解、學習日曆與紀錄重置。",

    [Parameter(Mandatory = $false)]
    [switch]$SkipChecks
)

$ErrorActionPreference = "Stop"

$WorkspaceRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$PubspecPath = Join-Path $WorkspaceRoot "app\pubspec.yaml"
$FlutterBat = "C:\src\flutter\bin\flutter.bat"

# 1. Read or bump version in app/pubspec.yaml
$pubspecContent = Get-Content -Path $PubspecPath -Raw -Encoding UTF8
if ($pubspecContent -match '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$') {
    $currentVer = $Matches[1]
    $currentBuild = [int]$Matches[2]
} else {
    throw "Could not parse version line in $PubspecPath"
}

if ([string]::IsNullOrWhiteSpace($Version)) {
    $Version = $currentVer
}
if ($BuildNumber -le 0) {
    if ($Version -ne $currentVer) {
        $BuildNumber = $currentBuild + 1
    } else {
        $BuildNumber = $currentBuild
    }
}

$newVersionLine = "version: $Version+$BuildNumber"
if ("$Version+$BuildNumber" -ne "$currentVer+$currentBuild") {
    Write-Host "[1/5] Updating app/pubspec.yaml -> $newVersionLine" -ForegroundColor Cyan
    $updatedPubspec = [regex]::Replace(
        $pubspecContent,
        '(?m)^version:\s*[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+\s*$',
        $newVersionLine
    )
    [System.IO.File]::WriteAllText($PubspecPath, $updatedPubspec, (New-Object System.Text.UTF8Encoding($false)))
} else {
    Write-Host "[1/5] Using version $Version+$BuildNumber from app/pubspec.yaml" -ForegroundColor Cyan
}

# 2. Ensure ASCII V: drive mapping for non-ASCII Windows workspace paths
if (-not (Test-Path "V:\")) {
    Write-Host "[2/5] Mapping V: -> $WorkspaceRoot" -ForegroundColor Cyan
    subst V: $WorkspaceRoot
} else {
    Write-Host "[2/5] Using existing V: drive mapping" -ForegroundColor Cyan
}

Push-Location "V:\app"
try {
    if (-not $SkipChecks) {
        Write-Host "[3/5] Running flutter analyze & flutter test..." -ForegroundColor Cyan
        & $FlutterBat analyze --no-fatal-infos
        if ($LASTEXITCODE -ne 0) { throw "flutter analyze failed" }
        & $FlutterBat test
        if ($LASTEXITCODE -ne 0) { throw "flutter test failed" }
    } else {
        Write-Host "[3/5] Skipping analyze/test (-SkipChecks)" -ForegroundColor Yellow
    }

    Write-Host "[4/5] Building Android Release APK (v$Version+$BuildNumber)..." -ForegroundColor Cyan
    & $FlutterBat build apk --release
    if ($LASTEXITCODE -ne 0) { throw "flutter build apk --release failed" }
} finally {
    Pop-Location
}

# 5. Export to versioned releases/v<Version>/ folder
$builtApk = Join-Path $WorkspaceRoot "app\build\app\outputs\flutter-apk\app-release.apk"
if (-not (Test-Path $builtApk)) {
    throw "Expected APK not found at $builtApk"
}

$releaseDir = Join-Path $WorkspaceRoot "releases\v$Version"
New-Item -ItemType Directory -Force -Path $releaseDir | Out-Null

$apkFileName = "GXTRO_Vocallow_v$Version.apk"
$targetApk = Join-Path $releaseDir $apkFileName
Copy-Item -Path $builtApk -Destination $targetApk -Force

$fileInfo = Get-Item $targetApk
$sizeMb = [Math]::Round($fileInfo.Length / 1MB, 2)
$sha256 = (Get-FileHash -Path $targetApk -Algorithm SHA256).Hash
$builtAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss zzz")

$versionTxtPath = Join-Path $releaseDir "VERSION.txt"
$versionTxt = @"
App: GXTRO Vocallow
Package: com.gxtro.vocallow
Version: v$Version
Build: $BuildNumber
APK: $apkFileName
Size: $sizeMb MB ($($fileInfo.Length) bytes)
SHA-256: $sha256
BuiltAt: $builtAt
"@
[System.IO.File]::WriteAllText($versionTxtPath, $versionTxt, (New-Object System.Text.UTF8Encoding($false)))

$releaseNotesPath = Join-Path $releaseDir "RELEASE_NOTES.md"
$releaseNotes = @"
# GXTRO Vocallow v$Version (Build $BuildNumber)

> 建置時間：$builtAt  
> 安裝檔：``$apkFileName``（$sizeMb MB）

## 版本摘要
$ReleaseSummary

## 安裝方式（Android）
1. 下載 ``$apkFileName``
2. 開啟檔案並允許「安裝未知來源應用程式」即可安裝或直接覆蓋更新（學習紀錄會完整保留）

## 檔案資訊與校驗
| 項目 | 內容 |
| :--- | :--- |
| 版本號 | ``v$Version+$BuildNumber`` |
| 檔名 | ``$apkFileName`` |
| 檔案大小 | $sizeMb MB |
| SHA-256 | ``$sha256`` |
| GitHub Release Tag | ``v$Version`` |
"@
[System.IO.File]::WriteAllText($releaseNotesPath, $releaseNotes, (New-Object System.Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "[5/5] Release bundle exported successfully!" -ForegroundColor Green
Write-Host "  Folder : $releaseDir"
Write-Host "  APK    : $targetApk ($sizeMb MB)"
Write-Host "  Version: $versionTxtPath"
Write-Host "  Notes  : $releaseNotesPath"
Write-Host "  SHA256 : $sha256"
