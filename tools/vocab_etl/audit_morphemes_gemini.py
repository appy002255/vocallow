#!/usr/bin/env python3
"""Batch-audit and refine GSAT English word morpheme decompositions using Gemini API
grounded in MorphoLex-en psycholinguistic segmentations.

SECURITY: Reads API key strictly from environment variable `GEMINI_API_KEY`.
Never hardcodes or writes keys to disk.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sqlite3
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
MORPHOLEX_PATH = ROOT / "tools" / "vocab_etl" / "data" / "external" / "morpholex_map.json"
OUT_JSONL = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "api_morpheme_audit.jsonl"

MODEL = "gemini-3.5-flash-lite"
API_URL_TEMPLATE = (
    "https://generativelanguage.googleapis.com/v1beta/models/"
    "{model}:generateContent?key={key}"
)

SYSTEM_PROMPT = """You are an expert English etymologist and Taiwanese GSAT (學測) vocabulary editor.
For each English word in the input JSON array, verify or produce an ACCURATE, PEDAGOGICALLY CLEAN morphological breakdown in Traditional Chinese (繁體中文).

CRITICAL RULES:
1. NEVER invent folk etymologies or split monomorphemic words (e.g. `fly`, `flu`, `butter`, `apple`, `flourish`, `water`, `table`, `pencil`). For these, set `"kind": "base"` and `"parts": []`.
2. NEVER emit a broken breakdown that drops the middle root (e.g. NEVER split `abbreviate` into `ab + ate` without `brev`!). Every part of a non-base word must account for the real word structure.
3. For **compound words** made of 2+ real standalone English words (e.g. `butterfly` = `butter` + `fly`, `notebook` = `note` + `book`, `rainbow` = `rain` + `bow`, `sunflower` = `sun` + `flower`, `classroom` = `class` + `room`), set `"kind": "compound"` and list each component with `"type": "word"`, `"form"` = lowercase standalone English word, `"zh"` = concise Traditional Chinese meaning.
4. For **affixed / Latin-Greek root words** (e.g. `abbreviate` = `ad-`(朝向/加強) + `brev`(短) + `-ate`(使…), `convenient` = `con-`(共同) + `ven`(來) + `-ent`(形容詞), `abnormal` = `ab-`(離開) + `norm`(規範) + `-al`(…的)), set `"kind": "affixed"`.
   - Use canonical etymological forms for assimilated prefixes: e.g. `ab-` in `abbreviate` is `form: "ad-"`, `surface: "ab"`, `zh: "朝向、加強"`.
   - Use `"type"` in `["prefix", "root", "suffix", "word"]`.
   - If the word is derived from a simpler English word (e.g. `decision` -> `decide`, `reversible` -> `reverse`, `unpredictable` -> `predictable`, `happiness` -> `happy`), set `"parent_stem"` to that exact lowercase English word; otherwise `null`.
5. Keep `"zh"` ultra concise (2–6 Traditional Chinese characters, e.g. `"短、簡潔"`, `"奶油"`, `"共同、一起"`, `"能夠…的"`).

Return ONLY a JSON array matching this exact schema:
[
  {
    "word": "butterfly",
    "kind": "compound",
    "parent_stem": null,
    "parts": [
      {"type": "word", "form": "butter", "surface": "butter", "zh": "奶油"},
      {"type": "word", "form": "fly", "surface": "fly", "zh": "飛、蒼蠅"}
    ]
  }
]
"""


def extract_clean_token(word: str) -> str:
    token = word.strip().lower()
    token = re.sub(r"\([^)]*\)", "", token).strip()
    if " " in token:
        return ""
    if "-" in token:
        parts = [p for p in token.split("-") if p.isalpha()]
        token = "".join(parts)
    return token if token.isalpha() else ""


def load_candidates(test_sample_only: bool = False) -> list[dict[str, Any]]:
    morpholex: dict[str, str] = {}
    if MORPHOLEX_PATH.exists():
        morpholex = json.loads(MORPHOLEX_PATH.read_text(encoding="utf-8"))

    conn = sqlite3.connect(str(DB_PATH))
    rows = conn.execute(
        """
        SELECT word_lower, pos, zh_meaning, root_breakdown
        FROM words
        WHERE is_active = 1 AND gsat_level BETWEEN 1 AND 6
        ORDER BY gsat_level ASC, word_lower ASC;
        """
    ).fetchall()
    conn.close()

    priority_words = {
        "butterfly", "fly", "flu", "butter", "abbreviate", "abnormal",
        "absorb", "notebook", "rainbow", "dragonfly", "convenient",
        "convene", "reversible", "decision", "abundant", "manage",
        "flourish", "sustainable", "unpredictable", "biology",
        "telescope", "contradict", "classroom", "sunflower",
    }

    seen: set[str] = set()
    candidates: list[dict[str, Any]] = []
    for wl, pos, zh, breakdown in rows:
        token = extract_clean_token(wl)
        if not token or token in seen:
            continue
        seen.add(token)

        seg = morpholex.get(token, "")
        raw_tokens = re.findall(r"<([^<>(){}]+)<|\(([^<>(){}]+)\)|>([^<>(){}]+)>", seg) if seg else []
        is_multi = len(raw_tokens) >= 2
        has_breakdown = bool((breakdown or "").strip())

        if test_sample_only:
            if token not in priority_words:
                continue
        else:
            # Audit all multi-morpheme/compound words, all currently broken-down words,
            # words missing from MorphoLex, or words >= 7 chars (catches opaque Latin compounds).
            if not (is_multi or has_breakdown or not seg or len(token) >= 7 or token in priority_words):
                continue

        candidates.append({
            "word": token,
            "pos": pos or "",
            "zh": (zh or "")[:40],
            "morpholex": seg,
            "current": breakdown or "",
        })

    return candidates


def load_done_words() -> set[str]:
    done: set[str] = set()
    if not OUT_JSONL.exists():
        return done
    with OUT_JSONL.open("r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                obj = json.loads(line)
                w = obj.get("word")
                if isinstance(w, str) and w:
                    done.add(w.lower())
            except json.JSONDecodeError:
                continue
    return done


def call_gemini(api_key: str, batch: list[dict[str, Any]]) -> list[dict[str, Any]]:
    url = API_URL_TEMPLATE.format(model=MODEL, key=api_key)
    payload = {
        "systemInstruction": {"parts": [{"text": SYSTEM_PROMPT}]},
        "contents": [
            {
                "role": "user",
                "parts": [
                    {
                        "text": "Audit and decompose these GSAT English words:\n"
                        + json.dumps(batch, ensure_ascii=False)
                    }
                ],
            }
        ],
        "generationConfig": {
            "temperature": 0.1,
            "responseMimeType": "application/json",
        },
    }
    data = json.dumps(payload).encode("utf-8")

    for attempt in range(5):
        req = urllib.request.Request(
            url,
            data=data,
            headers={"Content-Type": "application/json"},
        )
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                resp_json = json.loads(resp.read().decode("utf-8"))
            text = resp_json["candidates"][0]["content"]["parts"][0]["text"]
            parsed = json.loads(text)
            if isinstance(parsed, list):
                return parsed
            raise ValueError("Expected JSON list from Gemini")
        except urllib.error.HTTPError as e:
            err_body = e.read().decode("utf-8", errors="replace")
            if e.code in (429, 500, 503) and attempt < 4:
                wait = (attempt + 1) * 12
                print(f"  [HTTP {e.code}] Backing off {wait}s...", flush=True)
                time.sleep(wait)
                continue
            raise RuntimeError(f"HTTP {e.code}: {err_body[:300]}") from e
        except Exception as e:
            if attempt < 3:
                wait = (attempt + 1) * 6
                print(f"  [Retry {attempt+1}] {type(e).__name__}: {e} (wait {wait}s)", flush=True)
                time.sleep(wait)
                continue
            raise
    return []


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--batch-size", type=int, default=45)
    parser.add_argument("--delay", type=float, default=3.0)
    parser.add_argument("--limit-batches", type=int, default=0)
    parser.add_argument("--test-sample", action="store_true")
    args = parser.parse_args()

    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        print("ERROR: Set GEMINI_API_KEY environment variable first.", file=sys.stderr)
        sys.exit(1)

    OUT_JSONL.parent.mkdir(parents=True, exist_ok=True)
    candidates = load_candidates(test_sample_only=args.test_sample)
    done = load_done_words()
    remaining = [c for c in candidates if c["word"] not in done]

    total_batches = (len(remaining) + args.batch_size - 1) // args.batch_size
    if args.limit_batches > 0:
        total_batches = min(total_batches, args.limit_batches)

    print(
        f"Candidates: {len(candidates)} | Already done: {len(done)} | "
        f"Remaining: {len(remaining)} | Batches to run: {total_batches}",
        flush=True,
    )

    for b_idx in range(total_batches):
        chunk = remaining[b_idx * args.batch_size : (b_idx + 1) * args.batch_size]
        t0 = time.time()
        results = call_gemini(api_key, chunk)
        valid_count = 0
        with OUT_JSONL.open("a", encoding="utf-8") as f:
            for item in results:
                if isinstance(item, dict) and isinstance(item.get("word"), str):
                    item["word"] = item["word"].strip().lower()
                    f.write(json.dumps(item, ensure_ascii=False) + "\n")
                    valid_count += 1
        dt = time.time() - t0
        print(
            f"  Batch {b_idx + 1}/{total_batches}: {valid_count}/{len(chunk)} words saved ({dt:.1f}s)",
            flush=True,
        )
        if b_idx + 1 < total_batches:
            time.sleep(args.delay)

    print("Audit run finished.", flush=True)


if __name__ == "__main__":
    main()
