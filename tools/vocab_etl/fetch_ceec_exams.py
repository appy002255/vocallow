"""Fetch official CEEC GSAT English past exam & answer PDFs (111-115學年度).

Source: https://www.ceec.edu.tw/xmfile?xsmsid=0J052424829869345634
Copyright: College Entrance Examination Center (CEEC) Foundation.
Used strictly for personal / non-profit study with attribution.
"""

from __future__ import annotations

import argparse
import html as html_lib
import json
import re
import ssl
import urllib.parse
import urllib.request
from pathlib import Path

CEEC_BASE = "https://www.ceec.edu.tw"
CEEC_INDEX_URL = f"{CEEC_BASE}/xmfile?xsmsid=0J052424829869345634"


def fetch_html(url: str) -> str:
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) GXTRO-Vocallow-ETL/1.0"},
    )
    ctx = ssl.create_default_context()
    with urllib.request.urlopen(req, timeout=20, context=ctx) as resp:
        return resp.read().decode("utf-8", errors="ignore")


def discover_english_exam_pdfs(years: set[int], max_pages: int = 12) -> dict[int, dict[str, str]]:
    """Return {year: {'exam_url': ..., 'ans_url': ...}} for requested ROC years across CEEC pages."""
    found: dict[int, dict[str, str]] = {}

    for page in range(1, max_pages + 1):
        url = f"{CEEC_INDEX_URL}&page={page}"
        page_html = fetch_html(url)

        for m in re.finditer(r'<a\b([^>]*)>(.*?)</a>', page_html, re.S | re.I):
            attrs = m.group(1)
            href_m = re.search(r'href=["\']([^"\']+)["\']', attrs, re.I)
            if not href_m:
                continue
            href = html_lib.unescape(href_m.group(1)).strip()
            if not href.lower().endswith(".pdf"):
                continue
            title_m = re.search(r'title=["\']([^"\']*)["\']', attrs, re.I)
            title = html_lib.unescape(title_m.group(1)).strip() if title_m else ""
            text = re.sub(r"<[^>]+>", " ", m.group(2))
            text = re.sub(r"\s+", " ", html_lib.unescape(text)).strip()

            if "英文" not in title and "英文" not in text:
                continue
            year_m = re.search(r"(1[01]\d)\s*(?:年|學年度)?\s*學測", title) or re.search(r"(1[01]\d)", title)
            if not year_m:
                continue
            year = int(year_m.group(1))
            if years and year not in years:
                continue

            full_url = urllib.parse.urljoin(CEEC_BASE + "/", href)
            slot = found.setdefault(year, {})
            if ("試題內容" in text or "試題" in text) and "答案" not in text and "非選擇" not in text and "exam_url" not in slot:
                slot["exam_url"] = full_url
                slot["exam_title"] = title
            elif "答案" in text and "非選擇" not in text and "ans_url" not in slot:
                slot["ans_url"] = full_url
                slot["ans_title"] = title

        if years and all(y in found and "exam_url" in found[y] and "ans_url" in found[y] for y in years):
            break

    return found


def download_file(url: str, dest: Path) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 1000:
        return dest
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) GXTRO-Vocallow-ETL/1.0"},
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        data = resp.read()
    dest.write_bytes(data)
    return dest


def main() -> None:
    parser = argparse.ArgumentParser(description="Download CEEC GSAT English exam & answer PDFs.")
    parser.add_argument("--years", default="115,114,113,112,111,110,109,108,107,106", help="Comma-separated ROC years.")
    parser.add_argument("--out-dir", default="tools/vocab_etl/data/exams", help="Output directory.")
    parser.add_argument("--list-only", action="store_true")
    args = parser.parse_args()

    years = {int(y.strip()) for y in args.years.split(",") if y.strip()}
    discovered = discover_english_exam_pdfs(years)
    if args.list_only:
        print(json.dumps(discovered, ensure_ascii=False, indent=2))
        return

    out_dir = Path(args.out_dir)
    downloaded = []
    for year in sorted(discovered.keys(), reverse=True):
        info = discovered[year]
        entry = {"year": year}
        if "exam_url" in info:
            p = download_file(info["exam_url"], out_dir / f"{year}_en_exam.pdf")
            entry["exam_pdf"] = str(p)
        if "ans_url" in info:
            p = download_file(info["ans_url"], out_dir / f"{year}_en_ans.pdf")
            entry["ans_pdf"] = str(p)
        downloaded.append(entry)

    print(json.dumps(downloaded, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
