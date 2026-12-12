#!/usr/bin/env python3
"""Deep etymology pass for GSAT words that MorphoLex marked as monomorphemic
(e.g. Latin/French/Greek borrowings like advantage, advance, experience, difficult,
explain, library, medicine, interest, present) while preserving truly atomic
Germanic/loan words (butter, kitchen, elephant, mountain) as base.

SECURITY: Reads API key strictly from environment variable `GEMINI_API_KEY`.
"""

from __future__ import annotations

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
BASE_AUDIT_JSONL = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "api_morpheme_audit.jsonl"
DEEP_OUT_JSONL = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "api_morpheme_deep.jsonl"

MODEL = "gemini-3.5-flash-lite"
API_URL_TEMPLATE = (
    "https://generativelanguage.googleapis.com/v1beta/models/"
    "{model}:generateContent?key={key}"
)

DEEP_PROMPT = """You are an expert English etymologist (Oxford English Dictionary / Etymonline standard) helping Taiwanese high school (GSAT 學測) students memorize vocabulary via authentic Latin, Greek, and Old French word roots.

For each English word in the input JSON array, determine whether it has **authentic, historically real** Latin/Greek/French/Old-English morphemes that help learners remember its meaning:

1. **DECOMPOSE (`"kind": "affixed"`)** whenever the word has real etymological roots/affixes, EVEN IF modern English doesn't use the root as a standalone word! Examples:
   - `advantage` -> `ad-` (朝向/加強) + `vant/ante` (在前) + `-age` (名詞狀態)
   - `advance` -> `ad-` (朝向) + `vance/ante` (在前)
   - `difficult` -> `dis-` (不) + `fic/fac` (做) + `-ult` (形容詞尾)
   - `experience` -> `ex-` (徹底/出) + `peri` (嘗試/經驗) + `-ence` (名詞)
   - `explain` -> `ex-` (出) + `plain/plan` (平、清楚)
   - `interest` -> `inter-` (在…之間) + `est` (存在)
   - `present` -> `pre-` (在前) + `sent/ess` (存在)
   - `library` -> `libr` (書) + `-ary` (場所)
   - `medicine` -> `med` (治療) + `-icine` (名詞)
   - `language` -> `lingu/langu` (舌頭、語言) + `-age` (名詞)
   - `accept` -> `ad-` (surface `ac`, 朝向) + `cept` (拿取)
   - `aspect` -> `ad-` (surface `a`, 朝向) + `spect` (看)
   - `debate` -> `de-` (向下/徹底) + `bat` (打擊、爭論)
   - `expand` -> `ex-` (向外) + `pand` (展開)
   - `expect` -> `ex-` (向外) + `spect` (看)
   - `export` -> `ex-` (向外) + `port` (搬運)
   - `import` -> `in-` (surface `im`, 向內) + `port` (搬運)
   - `include` -> `in-` (向內) + `clud` (關閉、包入)
   - `predict` -> `pre-` (預先) + `dict` (說)
   - `prevent` -> `pre-` (在前面) + `vent` (來、擋住)

2. **COMPOUND (`"kind": "compound"`)** if made of 2+ standalone English words (e.g. `breakfast` = `break` + `fast`, `cupboard` = `cup` + `board`, `forecast` = `fore` + `cast`).

3. **KEEP AS BASE (`"kind": "base"`, `"parts": []`)** ONLY for truly atomic / single-root words with no meaningful pedagogical breakdown (e.g. `butter`, `brother`, `daughter`, `elephant`, `chocolate`, `kitchen`, `mountain`, `apple`, `table`, `water`, `pencil`, `husband`, `hundred`, `window`, `island`, `orange`, `animal`, `garden`, `market`, `silver`). NEVER invent fake folk etymologies!

4. **ZERO MISSING MIDDLE**: Every `"affixed"` word MUST include its core `"root"` (never just prefix + suffix with an unexplained middle!). Keep `"zh"` ultra concise (2–6 Traditional Chinese chars).

Return ONLY a JSON array:
[
  {
    "word": "advantage",
    "kind": "affixed",
    "parent_stem": null,
    "parts": [
      {"type": "prefix", "form": "ad-", "surface": "ad", "zh": "朝向、加強"},
      {"type": "root", "form": "vant", "surface": "vant", "zh": "在前、前進"},
      {"type": "suffix", "form": "-age", "surface": "age", "zh": "名詞狀態"}
    ]
  }
]
"""

LATIN_PREFIX_RE = re.compile(
    r"^(ab|ac|ad|af|ag|al|am|an|ap|ar|as|at|be|bi|co|col|com|con|cor|de|di|dis|ef|em|en|ex|il|im|in|ir|ob|oc|of|op|per|pre|pro|re|se|sub|suc|suf|sug|sup|sur|sus|sym|syn|trans|un)"
)


def extract_clean_token(word: str) -> str:
    token = word.strip().lower()
    token = re.sub(r"\([^)]*\)", "", token).strip()
    if " " in token:
        return ""
    if "-" in token:
        parts = [p for p in token.split("-") if p.isalpha()]
        token = "".join(parts)
    return token if token.isalpha() else ""


def load_deep_candidates() -> list[dict[str, Any]]:
    already_decomposed: set[str] = set()
    if BASE_AUDIT_JSONL.exists():
        with BASE_AUDIT_JSONL.open("r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                try:
                    d = json.loads(line)
                    if d.get("kind") in ("affixed", "compound") and d.get("parts"):
                        already_decomposed.add(str(d.get("word", "")).lower())
                except json.JSONDecodeError:
                    continue

    conn = sqlite3.connect(str(DB_PATH))
    rows = conn.execute(
        """
        SELECT word_lower, pos, zh_meaning
        FROM words
        WHERE is_active = 1 AND gsat_level BETWEEN 1 AND 6
        ORDER BY gsat_level ASC, word_lower ASC;
        """
    ).fetchall()
    conn.close()

    seen: set[str] = set()
    out: list[dict[str, Any]] = []
    for wl, pos, zh in rows:
        token = extract_clean_token(wl)
        if not token or token in seen or token in already_decomposed:
            continue
        seen.add(token)
        # Re-audit all >= 6 char un-decomposed words, plus 5-char words with Latin/Greek prefixes
        if len(token) >= 6 or (len(token) == 5 and LATIN_PREFIX_RE.match(token)):
            out.append({"word": token, "pos": pos or "", "zh": (zh or "")[:36]})
    return out


def load_done() -> set[str]:
    done: set[str] = set()
    if not DEEP_OUT_JSONL.exists():
        return done
    with DEEP_OUT_JSONL.open("r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                d = json.loads(line)
                w = d.get("word")
                if isinstance(w, str) and w:
                    done.add(w.lower())
            except json.JSONDecodeError:
                continue
    return done


def call_gemini(api_key: str, batch: list[dict[str, Any]]) -> list[dict[str, Any]]:
    url = API_URL_TEMPLATE.format(model=MODEL, key=api_key)
    payload = {
        "systemInstruction": {"parts": [{"text": DEEP_PROMPT}]},
        "contents": [
            {
                "role": "user",
                "parts": [
                    {
                        "text": "Provide authentic etymological decompositions for these GSAT words:\n"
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
        req = urllib.request.Request(url, data=data, headers={"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                resp_json = json.loads(resp.read().decode("utf-8"))
            text = resp_json["candidates"][0]["content"]["parts"][0]["text"]
            parsed = json.loads(text)
            if isinstance(parsed, list):
                return parsed
            raise ValueError("Expected JSON list")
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
                print(f"  [Retry {attempt+1}] {e} (wait {wait}s)", flush=True)
                time.sleep(wait)
                continue
            raise
    return []


def main() -> None:
    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        print("ERROR: Set GEMINI_API_KEY env var.", file=sys.stderr)
        sys.exit(1)

    DEEP_OUT_JSONL.parent.mkdir(parents=True, exist_ok=True)
    candidates = load_deep_candidates()
    done = load_done()
    remaining = [c for c in candidates if c["word"] not in done]
    batch_size = 50
    total_batches = (len(remaining) + batch_size - 1) // batch_size

    print(
        f"Deep etymology candidates: {len(candidates)} | Done: {len(done)} | "
        f"Remaining: {len(remaining)} | Batches: {total_batches}",
        flush=True,
    )

    for b_idx in range(total_batches):
        chunk = remaining[b_idx * batch_size : (b_idx + 1) * batch_size]
        t0 = time.time()
        results = call_gemini(api_key, chunk)
        saved = 0
        with DEEP_OUT_JSONL.open("a", encoding="utf-8") as f:
            for item in results:
                if isinstance(item, dict) and isinstance(item.get("word"), str):
                    item["word"] = item["word"].strip().lower()
                    f.write(json.dumps(item, ensure_ascii=False) + "\n")
                    saved += 1
        print(
            f"  Deep Batch {b_idx + 1}/{total_batches}: {saved}/{len(chunk)} saved ({time.time()-t0:.1f}s)",
            flush=True,
        )
        if b_idx + 1 < total_batches:
            time.sleep(1.5)

    print("Deep etymology pass finished.", flush=True)


if __name__ == "__main__":
    main()
