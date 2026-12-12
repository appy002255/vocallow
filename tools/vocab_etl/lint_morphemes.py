#!/usr/bin/env python3
"""Deterministic rule-based morpheme linter for GXTRO Vocallow.

Flags high-probability broken decompositions across all 6,166 GSAT words:
1. No Root: Has prefix/suffix links but zero root links (excluding verified compounds).
2. Low Coverage: Sum of matched surface lengths / token length < 0.75.
3. Assimilated Prefix Violation: e.g. `ac-` not followed by `c`/`q`, `af-` not followed by `f`,
   `ap-` not followed by `p`, `ar-` not followed by `r`, `as-` not followed by `s`, `at-` not followed by `t`,
   `im-`/`com-` not followed by `b`/`m`/`p`, `il-`/`col-` not followed by `l`, `ir-`/`cor-` not followed by `r`.
"""

from __future__ import annotations

import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
STEM_DART_PATH = ROOT / "app" / "lib" / "utils" / "verified_stem_map.dart"
REPORT_PATH = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "morpheme_lint_report.json"

ASSIMILATION_RULES: dict[str, set[str]] = {
    "ac": {"c", "q"},
    "af": {"f"},
    "ag": {"g"},
    "al": {"l"},
    "ap": {"p"},
    "ar": {"r"},
    "as": {"s"},
    "at": {"t"},
    "im": {"b", "m", "p"},
    "il": {"l"},
    "ir": {"r"},
    "com": {"b", "m", "p"},
    "col": {"l"},
    "cor": {"r"},
    "ef": {"f"},
    "op": {"p"},
    "oc": {"c"},
    "suc": {"c"},
    "suf": {"f"},
    "sup": {"p"},
}


def extract_clean_token(word: str) -> str:
    token = word.strip().lower()
    token = re.sub(r"\([^)]*\)", "", token).strip()
    if " " in token:
        return ""
    if "-" in token:
        parts = [p for p in token.split("-") if p.isalpha()]
        token = "".join(parts)
    return token if token.isalpha() else ""


def scan_database(db_path: Path = DB_PATH) -> list[dict[str, object]]:
    conn = sqlite3.connect(str(db_path))
    words = conn.execute(
        "SELECT id, word, word_lower, gsat_level, root_breakdown FROM words WHERE is_active=1 AND gsat_level BETWEEN 1 AND 6 ORDER BY gsat_level, word_lower;"
    ).fetchall()

    links_by_wid: dict[int, list[tuple[str, str, str, str, int, int]]] = {}
    for wid, mkey, mtype, canon, surf, s, e in conn.execute(
        """
        SELECT wm.word_id, m.morpheme_key, m.type, m.canonical_form, wm.matched_surface, wm.span_start, wm.span_end
        FROM word_morphemes wm
        JOIN morphemes m ON m.id = wm.morpheme_id
        ORDER BY wm.word_id, wm.order_index;
        """
    ).fetchall():
        links_by_wid.setdefault(wid, []).append((mkey, mtype, canon, surf, s, e))
    conn.close()

    # Load verifiedStemMap words (these have a real standalone English parent stem in Dart UI)
    stem_words: set[str] = set()
    if STEM_DART_PATH.exists():
        stem_words = set(
            re.findall(r"'([a-z]+)':\s*\(base:", STEM_DART_PATH.read_text(encoding="utf-8"))
        )

    flagged: list[dict[str, object]] = []
    seen_words: set[str] = set()

    for wid, word, word_lower, lvl, breakdown in words:
        token = extract_clean_token(word)
        if not token or token in seen_words:
            continue
        seen_words.add(token)

        links = links_by_wid.get(wid, [])
        if not links:
            continue

        reasons: list[str] = []
        types = [l[1] for l in links]
        has_root = "root" in types
        has_affix = ("prefix" in types) or ("suffix" in types)
        has_verified_stem = token in stem_words

        # Rule 1: No Root (and not backed by a WordNet-verified English parent stem)
        if has_affix and not has_root and not has_verified_stem:
            reasons.append("NO_ROOT")

        # Rule 2: Coverage < 75% (skip if backed by verified English stem + affix)
        covered_mask = [False] * len(token)
        for _mk, _mt, _cn, surf, s, e in links:
            s_idx = max(0, min(len(token), s))
            e_idx = max(s_idx, min(len(token), e))
            if e_idx == s_idx and surf:
                idx = token.find(surf.lower())
                if idx != -1:
                    s_idx, e_idx = idx, idx + len(surf)
            for i in range(s_idx, e_idx):
                covered_mask[i] = True
        coverage = sum(covered_mask) / len(token)
        if coverage < 0.75 and not has_verified_stem:
            reasons.append(f"LOW_COVERAGE({coverage:.0%})")

        # Rule 3: Assimilated Prefix Spelling Violation
        for mkey, mtype, _canon, surf, _s, _e in links:
            if mtype != "prefix":
                continue
            s_low = (surf or "").lower()
            allowed_next = ASSIMILATION_RULES.get(s_low)
            if allowed_next and token.startswith(s_low) and len(token) > len(s_low):
                next_ch = token[len(s_low)]
                if next_ch not in allowed_next:
                    reasons.append(f"ASSIMILATION_VIOLATION({s_low}+{next_ch})")

        if reasons:
            flagged.append(
                {
                    "word": token,
                    "level": lvl,
                    "breakdown": breakdown or "",
                    "coverage": round(coverage, 3),
                    "reasons": reasons,
                    "links": [f"{l[1]}:{l[2]}({l[3]})" for l in links],
                }
            )

    return flagged


def main() -> None:
    flagged = scan_database()
    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(json.dumps(flagged, ensure_ascii=False, indent=2), encoding="utf-8")

    by_rule: dict[str, int] = {}
    for item in flagged:
        for r in item["reasons"]:  # type: ignore[index]
            key = str(r).split("(")[0]
            by_rule[key] = by_rule.get(key, 0) + 1

    print(f"Total flagged words: {len(flagged)}")
    print("Breakdown by rule:", by_rule)
    for item in flagged[:30]:
        print(f"  {item['word']:16s} | {str(item['reasons']):38s} | {item['breakdown']}")


if __name__ == "__main__":
    main()
