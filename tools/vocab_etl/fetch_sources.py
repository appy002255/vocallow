"""Download MIT/BSD open-source dictionary assets for offline Phase A enrichment.

Sources (all permissive open-source licenses):
- CMUdict (BSD-2-Clause): https://github.com/cmusphinx/cmudict
- ipa-dict en_US (MIT): https://github.com/open-dict-data/ipa-dict
- ECDICT mini/full (MIT): https://github.com/skywind3000/ECDICT
"""

from __future__ import annotations

import json
import ssl
import urllib.request
from pathlib import Path

SOURCES = {
    "cmudict.dict": "https://raw.githubusercontent.com/cmusphinx/cmudict/master/cmudict.dict",
    "en_US.txt": "https://raw.githubusercontent.com/open-dict-data/ipa-dict/master/data/en_US.txt",
    "ecdict.csv": "https://raw.githubusercontent.com/skywind3000/ECDICT/master/ecdict.csv",
}


def download(url: str, dest: Path) -> dict[str, object]:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 10_000:
        return {"file": str(dest), "bytes": dest.stat().st_size, "status": "cached"}
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "Mozilla/5.0 GXTRO-Vocallow-ETL/1.0"},
    )
    ctx = ssl.create_default_context()
    with urllib.request.urlopen(req, timeout=60, context=ctx) as resp:
        data = resp.read()
    dest.write_bytes(data)
    return {"file": str(dest), "bytes": len(data), "status": "downloaded"}


def main() -> None:
    out_dir = Path("tools/vocab_etl/data/external")
    results = []
    for name, url in SOURCES.items():
        results.append(download(url, out_dir / name))
    print(json.dumps(results, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
