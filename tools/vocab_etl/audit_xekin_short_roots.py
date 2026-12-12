#!/usr/bin/env python3
"""Audit the remaining short/medium GSAT words that Xekin97/English_Wordroot_Collection
flags as having 2+ distinct roots/affixes (e.g. event, exit, final, error, media, bakery).

SECURITY: Reads GEMINI_API_KEY strictly from environment variable.
"""

from __future__ import annotations

import json
import os
import sqlite3
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
XEKIN_PATH = ROOT / "tools" / "vocab_etl" / "data" / "external" / "xekin_word_roots.json"
DEEP_OUT_JSONL = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "api_morpheme_deep.jsonl"

MODEL = "gemini-3.5-flash-lite"
API_URL = f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent"

PROMPT = """You are an expert English etymologist helping Taiwanese high school (GSAT 學測) students.
Each word below was flagged by an open-source etymology database (`xekin_roots`).
Verify whether it has an AUTHENTIC, helpful morphological breakdown:
- Examples to DECOMPOSE (`"kind": "affixed"`):
  - `event` -> `ex-` (surface `e`, 向外) + `vent` (來)
  - `exit` -> `ex-` (向外) + `it` (走)
  - `final` -> `fin` (結束、界限) + `-al` (…的)
  - `error` -> `err` (偏離、犯錯) + `-or` (名詞)
  - `media` -> `medi` (中間) + `-a` (名詞複數)
  - `medium` -> `medi` (中間) + `-um` (名詞)
  - `bakery` -> `bake` (烘烤) + `-ery` (場所)
  - `eastern` -> `east` (東方) + `-ern` (方向)
- Examples to KEEP AS BASE (`"kind": "base"`, `"parts": []`):
  - `ago`, `bottle`, `answer`, `away`, `animal` (single root without meaningful split for students)
- Every `"affixed"` word MUST include a real `"root"` and concise Traditional Chinese `"zh"` (2–5 chars).
Return ONLY a JSON array matching:
[{"word": "event", "kind": "affixed", "parent_stem": null, "parts": [{"type": "prefix", "form": "ex-", "surface": "e", "zh": "向外"}, {"type": "root", "form": "vent", "surface": "vent", "zh": "來"}]}]
"""


def main() -> None:
    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        print("ERROR: Set GEMINI_API_KEY env var.", file=sys.stderr)
        sys.exit(1)

    xk = json.loads(XEKIN_PATH.read_text(encoding="utf-8"))
    conn = sqlite3.connect(str(DB_PATH))
    gsat = conn.execute(
        "SELECT DISTINCT word_lower, pos, zh_meaning, root_breakdown "
        "FROM words WHERE is_active=1 AND gsat_level BETWEEN 1 AND 6"
    ).fetchall()
    conn.close()

    candidates = []
    seen = set()
    for wl, pos, zh, bd in gsat:
        if (bd or "").strip() or wl in seen:
            continue
        items = xk.get(wl, [])
        roots = [it["root"] for it in items if it["root"].strip("-") != wl]
        if len(roots) >= 2:
            seen.add(wl)
            candidates.append({
                "word": wl,
                "pos": pos or "",
                "zh": (zh or "")[:30],
                "xekin_roots": [(it["root"], it["meaning"][:40]) for it in items],
            })

    print(f"Xekin short-root candidates: {len(candidates)}", flush=True)
    batch_size = 45
    for i in range(0, len(candidates), batch_size):
        chunk = candidates[i : i + batch_size]
        payload = {
            "systemInstruction": {"parts": [{"text": PROMPT}]},
            "contents": [{"role": "user", "parts": [{"text": json.dumps(chunk, ensure_ascii=False)}]}],
            "generationConfig": {"temperature": 0.1, "responseMimeType": "application/json"},
        }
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
        print(f"  Batch {i//batch_size + 1}: saved {len(items)}/{len(chunk)}", flush=True)
        time.sleep(1.5)


if __name__ == "__main__":
    main()
