#!/usr/bin/env python3
"""Phase B: Resumable Batch LLM Refinement for GXTRO Vocallow.

Refines words in `ceec_111_enriched.json` that are missing GSAT-style example
sentences, polished Taiwan Traditional Chinese meanings, concise Learner English
definitions (`en_definition`), or root memory breakdowns.

Supports:
  - Gemini REST API (`GEMINI_API_KEY`, default model `gemini-2.5-flash`)
  - OpenAI-compatible API (`OPENAI_API_KEY` + optional `OPENAI_BASE_URL`)

Usage:
  # Test on 25 Level 4 words first:
  $env:GEMINI_API_KEY="your-key"
  python tools/vocab_etl/llm_refine_batch.py --levels 4 --limit 25

  # Full run for Level 3-5 (resumable if interrupted):
  python tools/vocab_etl/llm_refine_batch.py --levels 3,4,5 --batch-size 25
"""

from __future__ import annotations

import argparse
import json
import os
import re
import ssl
import time
import urllib.request
from pathlib import Path
from typing import Any

from enrich_vocab import (
    CURATED_MORPHEME_GLOSSARY,
    align_morpheme_spans,
    has_simplified_residual,
    normalize_ascii_quotes,
    to_taiwan_traditional,
    validate_morpheme_spans,
)

SYSTEM_PROMPT = """\
你是台灣高中學測英文教材主編。請為輸入的英文單字批次產出高品質學習欄位（回傳純 JSON，不要包 markdown）：
1. zh_meaning：道地台灣高中繁體中文（嚴禁簡體字與中國用語）；多詞性請分段（如 [v.] ...；[n.] ...）。
2. en_definition：1 句 10–18 字、CEFR B1 淺白易懂的英英釋義，一律使用半形單引號 '。
3. example_en：1 句 10–18 字、貼近台灣高中生活或學測閱讀主題（校園、科普、環境、文化）的自然英文例句，必須包含該目標單字（或其常見變化形），一律使用半形單引號 '。
4. example_zh：對應 example_en 的自然台灣繁體中文翻譯。
5. root_breakdown：若該字有真實字首／字根，寫 1 句簡短記憶公式（如 pre-(預先) + dict(說) → 預測）；基礎無字根字回傳 null，嚴禁硬湊。
回傳格式：
{"items": [{"word_key": "...", "zh_meaning": "...", "en_definition": "...", "example_en": "...", "example_zh": "...", "root_breakdown": null}]}
"""


def call_gemini(api_key: str, model: str, payload: dict[str, Any]) -> dict[str, Any]:
    if os.environ.get("GEMINI_USE_VERTEX") == "1":
        url = (
            f"https://aiplatform.googleapis.com/v1/publishers/google/models/"
            f"{model}:generateContent?key={api_key}"
        )
    else:
        url = (
            f"https://generativelanguage.googleapis.com/v1beta/models/"
            f"{model}:generateContent?key={api_key}"
        )
    body = {
        "systemInstruction": {"parts": [{"text": SYSTEM_PROMPT}]},
        "contents": [{"role": "user", "parts": [{"text": json.dumps(payload, ensure_ascii=False)}]}],
        "generationConfig": {
            "responseMimeType": "application/json",
            "temperature": 0.3,
        },
    }
    req = urllib.request.Request(
        url,
        data=json.dumps(body).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    ctx = ssl.create_default_context()
    last_err: Exception | None = None
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=120, context=ctx) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            text = data["candidates"][0]["content"]["parts"][0]["text"]
            return json.loads(text)
        except urllib.error.HTTPError as e:
            err_body = e.read().decode("utf-8", errors="ignore")
            last_err = RuntimeError(f"HTTP {e.code} from {model}: {err_body[:300]}")
            if e.code in (429, 500, 502, 503, 504) and attempt < 4:
                wait_s = 12 * (attempt + 1)
                print(f"[llm_refine] HTTP {e.code}; sleeping {wait_s}s before retry ({attempt+1}/4)...", flush=True)
                time.sleep(wait_s)
                continue
            raise last_err from e
        except Exception as e:
            last_err = e
            if attempt < 4:
                wait_s = 8 * (attempt + 1)
                print(f"[llm_refine] transient error ({type(e).__name__}); sleeping {wait_s}s...", flush=True)
                time.sleep(wait_s)
                continue
            raise
    raise RuntimeError(f"Failed after retries: {last_err}")


def call_openai_compatible(api_key: str, base_url: str, model: str, payload: dict[str, Any]) -> dict[str, Any]:
    url = f"{base_url.rstrip('/')}/chat/completions"
    body = {
        "model": model,
        "temperature": 0.3,
        "response_format": {"type": "json_object"},
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": json.dumps(payload, ensure_ascii=False)},
        ],
    }
    req = urllib.request.Request(
        url,
        data=json.dumps(body).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {api_key}",
        },
        method="POST",
    )
    ctx = ssl.create_default_context()
    try:
        with urllib.request.urlopen(req, timeout=90, context=ctx) as resp:
            data = json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="ignore")
        raise RuntimeError(f"HTTP {e.code} from {model}: {err_body[:400]}") from e
    text = data["choices"][0]["message"]["content"]
    return json.loads(text)


def _clean_outer_quotes(s: str) -> str:
    s = s.strip()
    if len(s) >= 2 and s[0] == "'" and s[-1] == "'":
        s = s[1:-1].strip()
    return s


def example_contains_target(example_en: str, word_rec: dict[str, Any]) -> bool:
    stem = re.sub(r"\(s\)$", "", word_rec["word"].lower()).strip()
    if len(stem) < 2:
        return True
    pattern = re.compile(rf"\b{re.escape(stem[:max(3, len(stem) - 1)])}[a-z]*\b", re.I)
    return bool(pattern.search(example_en))


def main() -> int:
    parser = argparse.ArgumentParser(description="Phase B batch LLM refinement for GXTRO Vocallow.")
    parser.add_argument("--in", dest="in_path", default="tools/vocab_etl/data/enriched/ceec_111_enriched.json")
    parser.add_argument("--out", dest="out_path", default="tools/vocab_etl/data/enriched/ceec_111_enriched.json")
    parser.add_argument("--levels", default="1,2,3,4,5,6", help="Comma-separated GSAT levels to refine.")
    parser.add_argument("--batch-size", type=int, default=25)
    parser.add_argument("--limit", type=int, default=0, help="Max words to process in this run (0 = all missing).")
    parser.add_argument("--provider", choices=["gemini", "openai"], default="gemini")
    parser.add_argument("--model", default="", help="Override model name.")
    args = parser.parse_args()

    in_path = Path(args.in_path)
    out_path = Path(args.out_path)
    payload = json.loads(in_path.read_text(encoding="utf-8"))
    words: list[dict[str, Any]] = payload["words"]

    target_levels = {int(x.strip()) for x in args.levels.split(",") if x.strip()}
    pending_idxs = [
        i
        for i, w in enumerate(words)
        if w.get("gsat_level", 0) in target_levels and not w.get("example_en")
    ]
    if args.limit > 0:
        pending_idxs = pending_idxs[: args.limit]

    print(f"[llm_refine] pending words needing GSAT examples: {len(pending_idxs)}")
    if not pending_idxs:
        return 0

    if args.provider == "gemini":
        api_key = os.environ.get("GEMINI_API_KEY", "").strip()
        model = args.model or "gemini-3.5-flash-lite"
        if not api_key:
            print("[llm_refine] ERROR: Please set GEMINI_API_KEY environment variable first.")
            return 1
    else:
        api_key = os.environ.get("OPENAI_API_KEY", "").strip()
        base_url = os.environ.get("OPENAI_BASE_URL", "https://api.openai.com/v1").strip()
        model = args.model or "gpt-4o-mini"
        if not api_key:
            print("[llm_refine] ERROR: Please set OPENAI_API_KEY environment variable first.")
            return 1

    refined_count = 0
    for start in range(0, len(pending_idxs), args.batch_size):
        chunk_idxs = pending_idxs[start : start + args.batch_size]
        req_payload = {
            "words": [
                {
                    "word_key": words[i]["word_key"],
                    "word": words[i]["word"],
                    "raw_headword": words[i]["raw_headword"],
                    "pos": words[i]["pos"],
                    "gsat_level": words[i]["gsat_level"],
                    "current_zh": words[i].get("zh_meaning", ""),
                }
                for i in chunk_idxs
            ]
        }
        try:
            if args.provider == "gemini":
                resp = call_gemini(api_key, model, req_payload)
            else:
                resp = call_openai_compatible(api_key, base_url, model, req_payload)
        except Exception as exc:
            print(f"[llm_refine] WARN batch at offset {start} failed ({exc}); skipping to next batch.", flush=True)
            time.sleep(5)
            continue

        items_by_key = {
            item["word_key"]: item for item in resp.get("items", []) if "word_key" in item
        }
        for i in chunk_idxs:
            w = words[i]
            patch = items_by_key.get(w["word_key"])
            if not patch:
                continue
            ex_en = _clean_outer_quotes(normalize_ascii_quotes(str(patch.get("example_en") or "")))
            ex_zh = _clean_outer_quotes(to_taiwan_traditional(str(patch.get("example_zh") or "")))
            en_def = _clean_outer_quotes(normalize_ascii_quotes(str(patch.get("en_definition") or "")))
            zh = _clean_outer_quotes(to_taiwan_traditional(str(patch.get("zh_meaning") or w.get("zh_meaning") or "")))

            if ex_en and example_contains_target(ex_en, w):
                w["example_en"] = ex_en
                if ex_zh and not has_simplified_residual(ex_zh):
                    w["example_zh"] = ex_zh
            if en_def:
                w["en_definition"] = en_def
            if zh and not has_simplified_residual(zh):
                w["zh_meaning"] = zh
            if patch.get("root_breakdown") and not w.get("root_breakdown"):
                w["root_breakdown"] = to_taiwan_traditional(str(patch["root_breakdown"]).strip())
            refined_count += 1

        # Checkpoint after every batch so progress is never lost
        out_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"[llm_refine] checkpoint saved: {refined_count}/{len(pending_idxs)}", flush=True)
        time.sleep(1.5)

    print(f"[llm_refine] done! Refined {refined_count} words. Next run build_seed_db.py + parse_ceec_exams.py.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
