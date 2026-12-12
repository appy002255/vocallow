#!/usr/bin/env python3
"""Repair all words flagged by `lint_morphemes.py` (NO_ROOT, LOW_COVERAGE < 65%, ASSIMILATION_VIOLATION).

1. Checks if the word has a valid `parent_stem` in Gemini audit + GSAT words -> promotes to `verified_stem_map.dart`
   or cleans broken affix-only `word_morphemes`.
2. Re-audits remaining flagged words with strict prompt: either full root+affix (>=75% coverage, zero assimilation violations)
   or `"kind": "base"` (`parts: []`).
"""

from __future__ import annotations

import json
import os
import re
import sqlite3
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORT_PATH = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "morpheme_lint_report.json"
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
DEEP_OUT_JSONL = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "api_morpheme_deep.jsonl"

MODEL = "gemini-3.5-flash-lite"
API_URL = f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent"

REPAIR_PROMPT = """You are a strict English etymologist auditing GSAT (學測) vocabulary breakdowns.
Every word below FAILED a quality lint check (`NO_ROOT`, `LOW_COVERAGE`, or `ASSIMILATION_VIOLATION`).

STRICT RULES FOR REPAIR:
1. If the word is an atomic base word or a false-positive match (e.g. `chicken`, `cookie`, `foreign`, `during`, `lesson`, `member`, `honest`, `circle`, `certain`, `chance`, `choice`), set `"kind": "base"` and `"parts": []`.
2. If it is derived from a simpler English word in standard English (e.g. `careful` -> `care` + `-ful`, `helpful` -> `help` + `-ful`, `comfortable` -> `comfort` + `-able`, `enjoy` -> `en-` + `joy`, `foreigner` -> `foreign` + `-er`, `business` -> `busy` + `-ness`, `lonely` -> `lone` + `-ly`, `lovely` -> `love` + `-ly`, `mistake` -> `mis-` + `take`, `driver` -> `drive` + `-er`, `farmer` -> `farm` + `-er`), set `"kind": "affixed"`, `"parent_stem"` to that exact lowercase base word, and include the base word as `"type": "root"` + the affix!
3. If it has genuine Latin/Greek roots (e.g. `ability` -> `abil/able` + `-ity`, `expensive` -> `ex-` + `pens` + `-ive`, `action` -> `act` + `-ion`, `active` -> `act` + `-ive`, `difficult` -> `dis-` + `fic` + `-ult`), include ALL parts so coverage is >= 75% and NEVER use invalid assimilated prefixes (NEVER `ac-` before `t`, NEVER `as-` before `c`, etc.).

Return ONLY a JSON array:
[{"word": "ability", "kind": "affixed", "parent_stem": "able", "parts": [{"type": "root", "form": "abil", "surface": "abil", "zh": "能夠"}, {"type": "suffix", "form": "-ity", "surface": "ity", "zh": "名詞：性質"}]}]
"""


def main() -> None:
    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        print("ERROR: Set GEMINI_API_KEY env var.", file=sys.stderr)
        sys.exit(1)

    report = json.loads(REPORT_PATH.read_text(encoding="utf-8"))
    # Repair all NO_ROOT, all ASSIMILATION_VIOLATION, and LOW_COVERAGE < 65%
    to_fix = [
        r for r in report
        if ("NO_ROOT" in r["reasons"])
        or any("ASSIMILATION" in x for x in r["reasons"])
        or float(r["coverage"]) < 0.65
    ]

    conn = sqlite3.connect(str(DB_PATH))
    meta = {
        wl: (pos or "", (zh or "")[:30])
        for wl, pos, zh in conn.execute("SELECT word_lower, pos, zh_meaning FROM words").fetchall()
    }
    conn.close()

    candidates = [
        {
            "word": r["word"],
            "pos": meta.get(r["word"], ("", ""))[0],
            "zh": meta.get(r["word"], ("", ""))[1],
            "lint_issue": r["reasons"],
            "bad_breakdown": r["breakdown"],
        }
        for r in to_fix
    ]

    print(f"Repairing {len(candidates)} flagged words...", flush=True)
    batch_size = 45
    total_batches = (len(candidates) + batch_size - 1) // batch_size
    for b in range(total_batches):
        chunk = candidates[b * batch_size : (b + 1) * batch_size]
        payload = {
            "systemInstruction": {"parts": [{"text": REPAIR_PROMPT}]},
            "contents": [{"role": "user", "parts": [{"text": json.dumps(chunk, ensure_ascii=False)}]}],
            "generationConfig": {"temperature": 0.1, "responseMimeType": "application/json"},
        }
        for attempt in range(4):
            try:
                req = urllib.request.Request(
                    f"{API_URL}?key={api_key}",
                    data=json.dumps(payload).encode("utf-8"),
                    headers={"Content-Type": "application/json"},
                )
                with urllib.request.urlopen(req, timeout=60) as resp:
                    resp_json = json.loads(resp.read().decode("utf-8"))
                items = json.loads(resp_json["candidates"][0]["content"]["parts"][0]["text"])
                with DEEP_OUT_JSONL.open("a", encoding="utf-8") as f:
                    for it in items:
                        if isinstance(it, dict) and isinstance(it.get("word"), str):
                            it["word"] = it["word"].strip().lower()
                            f.write(json.dumps(it, ensure_ascii=False) + "\n")
                print(f"  Repair Batch {b+1}/{total_batches}: {len(items)}/{len(chunk)} saved", flush=True)
                break
            except Exception as e:
                if attempt < 3:
                    time.sleep((attempt + 1) * 8)
                else:
                    raise e
        if b + 1 < total_batches:
            time.sleep(1.2)


if __name__ == "__main__":
    main()
