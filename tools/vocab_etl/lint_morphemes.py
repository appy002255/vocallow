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

import argparse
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


def split_top_level_plus(text: str) -> list[str]:
    """Split a root_breakdown string on '+' only outside parentheses."""
    parts: list[str] = []
    depth = 0
    buf: list[str] = []
    for ch in text:
        if ch == "(":
            depth += 1
            buf.append(ch)
        elif ch == ")":
            depth = max(0, depth - 1)
            buf.append(ch)
        elif ch == "+" and depth == 0:
            part = "".join(buf).strip()
            if part:
                parts.append(part)
            buf = []
        else:
            buf.append(ch)
    tail = "".join(buf).strip()
    if tail:
        parts.append(tail)
    return parts


def has_balanced_parens(text: str) -> bool:
    depth = 0
    for ch in text:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth < 0:
                return False
    return depth == 0


FALSE_FRIEND_DART_BAN = {"better", "letter", "liver", "tower"}

FALSE_FRIEND_DB_BAN = {
    ("leg", "root:leg"),
    ("man", "root:man"),
    ("cord", "root:cord"),
    ("put", "root:put"),
    ("ten", "root:tain"),
    ("tin", "root:tain"),
    ("not", "root:gn"),
    ("rob", "root:rob"),
    ("son", "root:son"),
    ("but", "root:but"),
    ("scar", "root:scar"),
    ("sing", "root:sing"),
    ("lot", "root:lot"),
}

BANNED_FAKE_ROOTS = {
    "root:access", "root:accommodate", "root:appoint", "root:belief", "root:casual",
    "root:contend", "root:contest", "root:correspond", "root:critic", "root:depart",
    "root:detect", "root:difficult", "root:esteem", "root:estimate", "root:exaggerate",
    "root:execute", "root:exist", "root:import", "root:industry", "root:inform",
    "root:intellect", "root:investigate", "root:logic", "root:occasion", "root:occur",
    "root:observe", "root:orient", "root:rebel", "root:republic", "root:respect",
    "root:tenant", "root:translate", "root:ple", "root:exampl",
}

REQUIRED_PROMOTED_MORPHEMES = {
    "root:nucle", "root:lys", "root:facil", "root:discip", "root:trem",
    "suffix:-itude", "suffix:-ile", "suffix:-ics", "suffix:-acy", "suffix:-some",
    "prefix:di-", "suffix:-ine", "suffix:-etic", "prefix:ana-", "suffix:-ar", "suffix:-ry",
    "suffix:-icle",
}

REQUIRED_SELF_LINKS = {
    "ethic": "root:ethic", "text": "root:text", "textbook": "root:text",
    "act": "root:act", "form": "root:form", "part": "root:part",
    "press": "root:press", "sign": "root:sign", "real": "root:real",
    "civil": "root:civil", "class": "root:class", "cover": "root:cover",
    "claim": "root:claim", "mark": "root:mark", "opt": "root:opt",
    "firm": "root:firm", "work": "root:work", "hand": "root:hand",
    "particular": "root:part", "particle": "root:part", "counterpart": "root:part",
    "partner": "root:part", "party": "root:part", "parcel": "root:part",
}


def scan_strict_errors(
    db_path: Path = DB_PATH,
    stem_dart_path: Path = STEM_DART_PATH,
) -> list[dict[str, str]]:
    """Hard structural & data-quality guardrails that must pass with 0 errors."""
    errors: list[dict[str, str]] = []

    # 1. Dart verifiedStemMap false-friend leak check
    if stem_dart_path.exists():
        stem_words = set(
            re.findall(r"'([a-z]+)':\s*\(base:", stem_dart_path.read_text(encoding="utf-8"))
        )
        for bad in sorted(FALSE_FRIEND_DART_BAN & stem_words):
            errors.append({"rule": "FALSE_FRIEND_DART_LEAK", "target": bad, "detail": "Present in verified_stem_map.dart"})

    conn = sqlite3.connect(str(db_path))
    conn.row_factory = sqlite3.Row

    # 2. Assimilation violations from scan_database
    for item in scan_database(db_path):
        for r in item["reasons"]:  # type: ignore[index]
            if str(r).startswith("ASSIMILATION_VIOLATION"):
                errors.append({"rule": "ASSIMILATION_VIOLATION", "target": str(item["word"]), "detail": str(r)})

    # 3. POS parenthetical leak check
    for row in conn.execute("SELECT word_lower, pos FROM words WHERE is_active=1 AND pos LIKE '%(%'").fetchall():
        errors.append({"rule": "POS_PAREN_LEAK", "target": row["word_lower"], "detail": row["pos"]})

    # 4. Tier 4 syntax & Chinese semantic completeness check
    cjk_re = re.compile(r"[\u4e00-\u9fff]")
    for row in conn.execute(
        "SELECT word_lower, root_breakdown FROM words WHERE is_active=1 AND gsat_level BETWEEN 1 AND 6 AND root_breakdown IS NOT NULL AND TRIM(root_breakdown) != ''"
    ).fetchall():
        bd = row["root_breakdown"].strip()
        if not has_balanced_parens(bd):
            errors.append({"rule": "TIER4_SYNTAX_ERROR", "target": row["word_lower"], "detail": f"Unbalanced parens: {bd}"})
            continue
        for seg in split_top_level_plus(bd):
            if "(" not in seg or not seg.endswith(")") or not cjk_re.search(seg):
                errors.append({"rule": "TIER4_MISSING_CHINESE", "target": row["word_lower"], "detail": f"Missing (中文) in segment '{seg}' of '{bd}'"})

    # 5. Banned fake roots & variant collisions
    existing_morphemes = {}
    for m in conn.execute("SELECT id, morpheme_key, type, canonical_form, variants_json FROM morphemes").fetchall():
        mk = m["morpheme_key"]
        existing_morphemes[mk] = m
        if mk in BANNED_FAKE_ROOTS:
            errors.append({"rule": "FAKE_WHOLE_WORD_ROOT", "target": mk, "detail": "Banned fake/split root still exists"})
        variants = json.loads(m["variants_json"] or "[]")
        if mk == "root:lev" and "val" in variants:
            errors.append({"rule": "VARIANT_COLLISION", "target": mk, "detail": "'val' variant collides with root:val"})
        if mk == "root:mens" and "meter" in variants:
            errors.append({"rule": "VARIANT_COLLISION", "target": mk, "detail": "'meter' variant collides with root:meter"})

    # 6. Required promoted Tier 4 morphemes
    for req_mk in sorted(REQUIRED_PROMOTED_MORPHEMES):
        if req_mk not in existing_morphemes:
            errors.append({"rule": "DEAD_CHIP_MISSING_MORPHEME", "target": req_mk, "detail": "Missing from morphemes table"})

    # 7. False-friend DB links check
    for w_lower, mk in sorted(FALSE_FRIEND_DB_BAN):
        hit = conn.execute(
            """
            SELECT 1 FROM word_morphemes wm
            JOIN words w ON w.id = wm.word_id
            JOIN morphemes m ON m.id = wm.morpheme_id
            WHERE w.word_lower = ? AND m.morpheme_key = ?
            """,
            (w_lower, mk),
        ).fetchone()
        if hit:
            errors.append({"rule": "FALSE_FRIEND_DB_LINK", "target": f"{w_lower}->{mk}", "detail": "False-friend link must not exist"})

    # 8. Required self links check
    for w_lower, mk in sorted(REQUIRED_SELF_LINKS.items()):
        hit = conn.execute(
            """
            SELECT 1 FROM word_morphemes wm
            JOIN words w ON w.id = wm.word_id
            JOIN morphemes m ON m.id = wm.morpheme_id
            WHERE w.word_lower = ? AND m.morpheme_key = ?
            """,
            (w_lower, mk),
        ).fetchone()
        if not hit:
            errors.append({"rule": "MISSING_SELF_LINK", "target": f"{w_lower}->{mk}", "detail": "Root word missing self link"})

    # 9. Self-loop root check: root with word_count == 1 whose canonical_form equals that single word
    for row in conn.execute(
        """
        SELECT m.morpheme_key, m.canonical_form, w.word_lower
        FROM morphemes m
        JOIN word_morphemes wm ON wm.morpheme_id = m.id
        JOIN words w ON w.id = wm.word_id
        WHERE m.type = 'root' AND m.word_count = 1
        """
    ).fetchall():
        if row["canonical_form"].strip().lower() == row["word_lower"].strip().lower():
            errors.append({"rule": "SELF_LOOP_ROOT", "target": row["morpheme_key"], "detail": f"Single-word self-loop on '{row['word_lower']}'"})

    # 10. Halfwidth '...' ellipsis in words & morphemes
    for row in conn.execute(
        "SELECT word_lower FROM words WHERE is_active=1 AND (zh_meaning LIKE '%...%' OR example_zh LIKE '%...%' OR root_breakdown LIKE '%...%')"
    ).fetchall():
        errors.append({"rule": "HALFWIDTH_ELLIPSIS", "target": row["word_lower"], "detail": "Use fullwidth '…' instead of '...'"})
    for row in conn.execute(
        "SELECT morpheme_key FROM morphemes WHERE meaning_zh LIKE '%...%' OR memory_tip LIKE '%...%'"
    ).fetchall():
        errors.append({"rule": "HALFWIDTH_ELLIPSIS", "target": row["morpheme_key"], "detail": "Use fullwidth '…' instead of '...'"})

    # 11. Zero-word orphan morpheme check
    for row in conn.execute("SELECT morpheme_key FROM morphemes WHERE word_count = 0").fetchall():
        errors.append({"rule": "ORPHAN_ZERO_WORD_MORPHEME", "target": row["morpheme_key"], "detail": "word_count is 0"})

    # 12. word_morphemes order_index must follow span_start ascending
    wm_rows = conn.execute(
        """
        SELECT w.word_lower, wm.word_id, wm.morpheme_id, wm.order_index, wm.span_start, wm.span_end
        FROM word_morphemes wm
        JOIN words w ON w.id = wm.word_id
        ORDER BY wm.word_id, wm.order_index, wm.morpheme_id
        """
    ).fetchall()
    by_wid: dict[int, list[sqlite3.Row]] = {}
    for r in wm_rows:
        by_wid.setdefault(r["word_id"], []).append(r)
    for wid, items in by_wid.items():
        starts = [it["span_start"] for it in items if it["span_end"] > it["span_start"]]
        if starts != sorted(starts):
            errors.append({
                "rule": "ORDER_INDEX_MISMATCH",
                "target": items[0]["word_lower"],
                "detail": f"span_start order {starts} not ascending",
            })

    # 13. Dart verified_stem_map.dart & extra_derivations_map.dart integrity check
    pos_by_word: dict[str, str] = {}
    for r in conn.execute("SELECT word_lower, pos FROM words WHERE is_active=1").fetchall():
        clean_w = re.sub(r"\([^)]*\)", "", r["word_lower"]).strip().lower()
        existing_pos = pos_by_word.get(clean_w, "")
        pos_val = (r["pos"] or "").lower()
        pos_by_word[clean_w] = f"{existing_pos} {pos_val}".strip() if existing_pos else pos_val
    active_word_set = set(pos_by_word.keys())
    stem_entry_re = re.compile(
        r"'([^']+)':\s*\(base:\s*'([^']+)',\s*affixKey:\s*'([^']+)',\s*affixSurface:\s*'([^']*)',\s*isPrefix:\s*(true|false)\)"
    )
    for map_name in ("verified_stem_map.dart", "extra_derivations_map.dart"):
        map_path = ROOT / "app" / "lib" / "utils" / map_name
        if not map_path.exists():
            continue
        for deriv, base, akey, _asurf, _is_pref in stem_entry_re.findall(map_path.read_text(encoding="utf-8")):
            if akey not in existing_morphemes:
                errors.append({
                    "rule": "INVALID_STEM_AFFIX_KEY",
                    "target": f"{map_name}:{deriv}",
                    "detail": f"affixKey '{akey}' not in morphemes table",
                })
            if deriv not in active_word_set:
                errors.append({
                    "rule": "MISSING_STEM_WORD",
                    "target": f"{map_name}:{deriv}",
                    "detail": f"deriv '{deriv}' not in active words table",
                })
            elif akey == "suffix:-y" and "adj" not in pos_by_word.get(deriv, ""):
                errors.append({
                    "rule": "SUFFIX_Y_NON_ADJ",
                    "target": f"{map_name}:{deriv}",
                    "detail": f"suffix:-y requires adj POS, got '{pos_by_word.get(deriv, '')}'",
                })
            if base not in active_word_set:
                errors.append({
                    "rule": "MISSING_STEM_WORD",
                    "target": f"{map_name}:{deriv}",
                    "detail": f"base '{base}' not in active words table",
                })

    # 14. Core words (gsat_level > 0): pos tags must match [pos.] tags in zh_meaning
    pos_tag_re = re.compile(r"\[([a-z./]+)\]")
    for row in conn.execute(
        "SELECT word_key, pos, zh_meaning FROM words WHERE is_active=1 AND gsat_level > 0"
    ).fetchall():
        pos_set = {p.strip().rstrip(".").lower() for p in (row["pos"] or "").split("/") if p.strip()}
        zh_set: set[str] = set()
        for matched in pos_tag_re.findall(row["zh_meaning"] or ""):
            for part in matched.split("/"):
                part = part.strip().rstrip(".").lower()
                if part:
                    zh_set.add(part)
        if pos_set != zh_set:
            miss_zh = sorted(pos_set - zh_set)
            miss_pos = sorted(zh_set - pos_set)
            errors.append({
                "rule": "POS_ZH_MISMATCH",
                "target": row["word_key"],
                "detail": f"pos={row['pos']} miss_zh={miss_zh} miss_pos={miss_pos}",
            })

    conn.close()
    return errors


def main() -> None:
    parser = argparse.ArgumentParser(description="Lint morphemes and strict data-quality guardrails.")
    parser.add_argument("--strict", action="store_true", help="Exit 1 if any strict guardrail fails.")
    args = parser.parse_args()

    flagged = scan_database()
    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(json.dumps(flagged, ensure_ascii=False, indent=2), encoding="utf-8")

    by_rule: dict[str, int] = {}
    for item in flagged:
        for r in item["reasons"]:  # type: ignore[index]
            key = str(r).split("(")[0]
            by_rule[key] = by_rule.get(key, 0) + 1

    print(f"Total soft-flagged words: {len(flagged)}")
    print("Breakdown by soft rule:", by_rule)

    strict_errors = scan_strict_errors()
    strict_by_rule: dict[str, int] = {}
    for err in strict_errors:
        strict_by_rule[err["rule"]] = strict_by_rule.get(err["rule"], 0) + 1
    print(f"Total strict errors: {len(strict_errors)}")
    print("Breakdown by strict rule:", strict_by_rule)
    for err in strict_errors[:30]:
        print(f"  [{err['rule']}] {err['target']} | {err['detail']}")

    if args.strict and strict_errors:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
