#!/usr/bin/env python3
"""Apply Gemini 3.5 Flash Lite + MorphoLex audited morpheme decompositions
into gsat_vocab_seed.sqlite and generate verified_compound_map.dart.
"""

from __future__ import annotations

import json
import re
import sqlite3
import sys
from collections import Counter
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))
import expand_morphemes as em  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
AUDIT_JSONL = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "api_morpheme_audit.jsonl"
DEEP_JSONL = ROOT / "tools" / "vocab_etl" / "data" / "enriched" / "api_morpheme_deep.jsonl"
LATIN_ROOTS_JSON = ROOT / "latin_roots_7000.json"
COMPOUND_DART = ROOT / "app" / "lib" / "utils" / "verified_compound_map.dart"


def load_latin_roots_7000() -> tuple[list[dict[str, Any]], dict[str, dict[str, Any]]]:
    if not LATIN_ROOTS_JSON.exists():
        return [], {}
    data = json.loads(LATIN_ROOTS_JSON.read_text(encoding="utf-8"))
    roots = data.get("roots") or []
    example_to_family: dict[str, dict[str, Any]] = {}
    for r in roots:
        for ex in r.get("examples") or []:
            w = str(ex).strip().lower()
            if w:
                example_to_family.setdefault(w, r)
    return roots, example_to_family


def load_audit() -> dict[str, dict[str, Any]]:
    records: dict[str, dict[str, Any]] = {}
    if not AUDIT_JSONL.exists():
        raise FileNotFoundError(f"Audit file not found: {AUDIT_JSONL}")
    with AUDIT_JSONL.open("r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                obj = json.loads(line)
                w = str(obj.get("word", "")).strip().lower()
                if w:
                    records[w] = obj
            except json.JSONDecodeError:
                continue
    if DEEP_JSONL.exists():
        with DEEP_JSONL.open("r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                try:
                    obj = json.loads(line)
                    w = str(obj.get("word", "")).strip().lower()
                    if w:
                        # Later lines in deep log (including lint repairs) override earlier entries
                        records[w] = obj
                except json.JSONDecodeError:
                    continue
    return records


def norm_form(s: str) -> str:
    return re.sub(r"[^a-z]", "", s.lower())


def build_catalog_lookups(
    latin_roots: list[dict[str, Any]] | None = None,
) -> tuple[
    dict[str, tuple[str, str, str]],
    dict[str, tuple[str, str, str]],
    dict[str, tuple[str, str, str]],
    list[tuple[str, str, str, list[str], str, str, str, str]],
]:
    p_map: dict[str, tuple[str, str, str]] = {}
    r_map: dict[str, tuple[str, str, str]] = {}
    s_map: dict[str, tuple[str, str, str]] = {}

    catalog = [list(item) for item in em.MORPHEME_CATALOG]
    variant_to_idx: dict[str, int] = {}
    for idx, item in enumerate(catalog):
        if item[1] != "root":
            continue
        for f in [norm_form(c) for c in item[2].split("/")] + [norm_form(v) for v in item[3]]:
            if f:
                variant_to_idx.setdefault(f, idx)

    # Unify & enrich MORPHEME_CATALOG with the 124 curated families from latin_roots_7000.json
    extra_families: list[tuple[str, str, str, list[str], str, str, str, str]] = []
    for lr in (latin_roots or []):
        variants = [norm_form(v) for v in (lr.get("variants") or []) if norm_form(v)]
        if not variants:
            continue
        display = "/".join(v.strip() for v in str(lr.get("display", "")).split("/") if v.strip())
        meaning = str(lr.get("meaning", "")).strip()
        cat = str(lr.get("category", "")).strip()
        examples = ", ".join((lr.get("examples") or [])[:5])
        matched_idx = None
        for v in variants:
            if v in variant_to_idx:
                matched_idx = variant_to_idx[v]
                break
        if matched_idx is not None:
            existing = catalog[matched_idx]
            merged_variants = list(dict.fromkeys([norm_form(x) for x in existing[3]] + variants))
            existing[2] = display or existing[2]
            existing[3] = merged_variants
            if meaning and len(meaning) > len(existing[4]):
                existing[4] = meaning
            for v in merged_variants:
                variant_to_idx.setdefault(v, matched_idx)
        else:
            mkey = "root:" + str(lr.get("id", variants[0])).replace("root_", "")
            tip = f"{cat}：{examples}" if cat and examples else f"拉丁字根家族：{examples}"
            extra_families.append((mkey, "root", display or "/".join(variants), variants, meaning, "", "Latin", tip))

    unified_catalog = [tuple(x) for x in catalog] + extra_families

    for mkey, mtype, canon, variants, zh, _en, _orig, _tip in unified_catalog:
        entry = (mkey, canon, zh)
        all_forms = [norm_form(c) for c in canon.split("/")] + [norm_form(v) for v in variants]
        for form in all_forms:
            if not form:
                continue
            if mtype == "prefix":
                p_map.setdefault(form, entry)
            elif mtype == "root":
                r_map.setdefault(form, entry)
            elif mtype == "suffix":
                s_map.setdefault(form, entry)
    return p_map, r_map, s_map, unified_catalog  # type: ignore[return-value]


def match_part_to_catalog(
    ptype: str,
    form: str,
    surface: str,
    p_map: dict[str, tuple[str, str, str]],
    r_map: dict[str, tuple[str, str, str]],
    s_map: dict[str, tuple[str, str, str]],
) -> tuple[str, str, str] | None:
    nf = norm_form(form)
    ns = norm_form(surface)
    candidates = [x for x in (nf, ns) if x]

    if ptype == "prefix":
        for c in candidates:
            if c in p_map:
                return p_map[c]
            if c in r_map:
                return r_map[c]
    elif ptype == "suffix":
        for c in candidates:
            if c in s_map:
                return s_map[c]
            # Common suffix aliases
            if c in ("ient", "ant", "ent") and "ant" in s_map:
                return s_map["ant"]
            if c in ("ion", "tion", "sion", "ation", "ition") and "tion" in s_map:
                return s_map["tion"]
            if c in ("able", "ible") and "able" in s_map:
                return s_map["able"]
            if c in ("ance", "ence", "ancy", "ency") and "ance" in s_map:
                return s_map["ance"]
            if c in ("ous", "ious", "eous") and "ous" in s_map:
                return s_map["ous"]
            if c in ("ive", "ative", "itive") and "ive" in s_map:
                return s_map["ive"]
            if c in ("al", "ial", "ical", "ual") and "al" in s_map:
                return s_map["al"]
            if c in ("ary", "ory") and "ary" in s_map:
                return s_map["ary"]
            if c in ("ity", "ty") and "ity" in s_map:
                return s_map["ity"]
            if c in ("er", "or") and "er" in s_map:
                return s_map["er"]
    else:  # root or word
        for c in candidates:
            if c in r_map:
                return r_map[c]
            if c in ("bio", "geo", "eco", "tele", "auto", "micro", "macro", "photo", "hydro", "thermo", "contra", "counter", "multi", "poly", "mono", "semi", "self") and c in p_map:
                return p_map[c]
        # Prefix-stem match for roots (e.g. brevi -> brev, scope -> scop, vene -> ven)
        for c in candidates:
            if len(c) >= 4:
                for rk, entry in r_map.items():
                    if len(rk) >= 4 and (c.startswith(rk) or rk.startswith(c)):
                        return entry
    return None


def apply_to_db(
    db_path: Path,
    audit: dict[str, dict[str, Any]],
) -> tuple[dict[str, int], dict[str, list[tuple[str, str]]]]:
    conn = sqlite3.connect(str(db_path))
    conn.execute("PRAGMA foreign_keys = ON;")

    latin_roots, example_to_family = load_latin_roots_7000()
    p_map, r_map, s_map, unified_catalog = build_catalog_lookups(latin_roots)

    # Count unmapped roots from Gemini audit that appear in >= 2 words so we can promote them to real morphemes
    extra_root_counts: Counter[str] = Counter()
    extra_root_zh: dict[str, str] = {}
    for w, rec in audit.items():
        if rec.get("kind") != "affixed":
            continue
        for part in rec.get("parts") or []:
            if not isinstance(part, dict):
                continue
            ptype = str(part.get("type", "")).lower()
            form = str(part.get("form", "")).strip()
            surface = str(part.get("surface", "") or part.get("suffix_surface", "") or form).strip()
            zh = str(part.get("zh", "")).strip()
            if ptype == "root" and not match_part_to_catalog(ptype, form, surface, p_map, r_map, s_map):
                nf = norm_form(form)
                if len(nf) >= 3 and zh:
                    extra_root_counts[nf] += 1
                    extra_root_zh.setdefault(nf, zh)

    # Rebuild morphemes & word_morphemes cleanly
    conn.execute("DELETE FROM word_morphemes;")
    conn.execute("DELETE FROM morphemes;")
    conn.execute("UPDATE words SET root_breakdown = '';")

    morpheme_id_by_key: dict[str, int] = {}
    meaning_by_key: dict[str, str] = {}

    for mkey, mtype, canon, variants, zh, en, origin, tip in unified_catalog:
        cur = conn.execute(
            """
            INSERT INTO morphemes (
              morpheme_key, type, canonical_form, variants_json,
              meaning_zh, meaning_en, origin, memory_tip, word_count
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0);
            """,
            (mkey, mtype, canon, json.dumps(variants, ensure_ascii=False), zh, en, origin, tip),
        )
        morpheme_id_by_key[mkey] = cur.lastrowid
        meaning_by_key[mkey] = zh

    # Insert ALL promoted Gemini-verified roots (cnt >= 1) so no word ever loses its middle root
    promoted_roots = 0
    for nf, cnt in extra_root_counts.items():
        if cnt < 1 or len(nf) < 3:
            continue
        mkey = f"root:{nf}"
        if mkey in morpheme_id_by_key:
            continue
        zh = extra_root_zh[nf]
        cur = conn.execute(
            """
            INSERT INTO morphemes (
              morpheme_key, type, canonical_form, variants_json,
              meaning_zh, meaning_en, origin, memory_tip, word_count
            ) VALUES (?, 'root', ?, ?, ?, '', 'Latin/Greek', ?, 0);
            """,
            (mkey, nf, json.dumps([nf]), zh, f"由語言學詞源審核收錄之詞根 {nf}（{zh}）。"),
        )
        morpheme_id_by_key[mkey] = cur.lastrowid
        meaning_by_key[mkey] = zh
        r_map[nf] = (mkey, nf, zh)
        promoted_roots += 1

    words_rows = conn.execute(
        "SELECT id, word FROM words WHERE is_active = 1 AND gsat_level BETWEEN 1 AND 6;"
    ).fetchall()
    gsat_tokens = {em.extract_clean_token(w) for _, w in words_rows if em.extract_clean_token(w)}

    counts_by_mid: dict[int, int] = {}
    compounds_out: dict[str, list[tuple[str, str]]] = {}
    stats = {
        "audited_base": 0,
        "audited_compound": 0,
        "audited_affixed": 0,
        "promoted_roots": promoted_roots,
        "total_links": 0,
    }

    for word_id, word in words_rows:
        token = em.extract_clean_token(word)
        if not token:
            continue
        rec = audit.get(token)

        # Fallback: if missing or base in audit, check curated latin_roots_7000.json examples
        if (not rec or rec.get("kind") == "base") and token in example_to_family:
            fam = example_to_family[token]
            variants = sorted([norm_form(v) for v in (fam.get("variants") or []) if norm_form(v)], key=len, reverse=True)
            matched_v = next((v for v in variants if v in token and len(v) >= 3 and v != token), None)
            if matched_v:
                idx = token.find(matched_v)
                prefix_str = token[:idx]
                suffix_str = token[idx + len(matched_v) :]
                syn_parts: list[dict[str, str]] = []
                if prefix_str and prefix_str in p_map:
                    syn_parts.append({"type": "prefix", "form": prefix_str, "surface": prefix_str, "zh": ""})
                syn_parts.append({"type": "root", "form": matched_v, "surface": matched_v, "zh": str(fam.get("meaning", ""))})
                if suffix_str and suffix_str in s_map:
                    syn_parts.append({"type": "suffix", "form": suffix_str, "surface": suffix_str, "zh": ""})
                if len(syn_parts) >= 2 or len(matched_v) / len(token) >= 0.75:
                    rec = {"word": token, "kind": "affixed", "parent_stem": None, "parts": syn_parts}

        if not rec:
            continue

        kind = str(rec.get("kind", "base")).lower()
        parts = rec.get("parts") or []

        if kind == "base" or not parts:
            stats["audited_base"] += 1
            continue

        if kind == "compound":
            comp_items: list[tuple[str, str]] = []
            for p in parts:
                if not isinstance(p, dict):
                    continue
                pf = norm_form(str(p.get("form", "") or p.get("surface", "")))
                pzh = str(p.get("zh", "")).strip()
                if len(pf) >= 2 and pf != token:
                    comp_items.append((pf, pzh))
            if len(comp_items) >= 2:
                compounds_out[token] = comp_items
                bd = " + ".join(f"{pf}({pzh})" if pzh else pf for pf, pzh in comp_items)
                conn.execute("UPDATE words SET root_breakdown = ? WHERE id = ?;", (bd, word_id))
                stats["audited_compound"] += 1
            continue

        # kind == "affixed"
        hits: list[tuple[str, str, str, int, int]] = []
        seen_keys: set[str] = set()
        has_root_or_word = False
        cursor = 0

        for p in parts:
            if not isinstance(p, dict):
                continue
            ptype = str(p.get("type", "")).lower()
            form = str(p.get("form", "")).strip()
            surface = str(p.get("surface", "") or p.get("suffix_surface", "") or form).strip()
            if ptype == "word":
                nf = norm_form(form)
                if nf in gsat_tokens:
                    has_root_or_word = True
            matched = match_part_to_catalog(ptype, form, surface, p_map, r_map, s_map)
            if matched and matched[0] not in seen_keys:
                mkey, canon, _zh = matched
                surf_clean = norm_form(surface) or norm_form(form)
                s, e = em._find_span(token, surf_clean, cursor if ptype != "prefix" else 0)
                hits.append((mkey, canon, surf_clean, s, e))
                seen_keys.add(mkey)
                if mkey.startswith("root:"):
                    has_root_or_word = True
                cursor = max(cursor, e)

        # Strict Zero-Hole & Quality Invariant:
        # 1) Never emit prefix+suffix without a root unless prefix+suffix cover the whole word.
        # 2) Never emit affix-only (NO_ROOT) unless coverage >= 75% (e.g. standalone stem handled by Dart).
        # 3) Never emit assimilated prefix spelling violations (ac+t, af+non-f, ap+non-p, etc.).
        assim_rules = {
            "ac": {"c", "q"}, "af": {"f"}, "ag": {"g"}, "al": {"l"},
            "ap": {"p"}, "ar": {"r"}, "as": {"s"}, "at": {"t"},
            "im": {"b", "m", "p"}, "il": {"l"}, "ir": {"r"},
            "com": {"b", "m", "p"}, "col": {"l"}, "cor": {"r"},
            "ef": {"f"}, "op": {"p"}, "oc": {"c"},
        }
        violates_assim = False
        for mkey, _canon, surf, _s, _e in hits:
            if not mkey.startswith("prefix:"):
                continue
            allowed = assim_rules.get(surf)
            if allowed and token.startswith(surf) and len(token) > len(surf):
                if token[len(surf)] not in allowed:
                    violates_assim = True
                    break
        if violates_assim:
            continue

        has_p = any(h[0].startswith("prefix:") for h in hits)
        has_s = any(h[0].startswith("suffix:") for h in hits)
        has_r = any(h[0].startswith("root:") for h in hits)
        covered_len = sum(max(0, h[4] - h[3]) for h in hits)
        if not has_r:
            continue
        if len(hits) == 1 and covered_len / len(token) < 0.75:
            continue
        if len(hits) >= 2 and covered_len / len(token) < 0.60:
            continue
        if not hits:
            continue

        stats["audited_affixed"] += 1
        bd_parts: list[str] = []
        for order_idx, (mkey, canon, surface, s, e) in enumerate(hits):
            mid = morpheme_id_by_key[mkey]
            conn.execute(
                """
                INSERT OR IGNORE INTO word_morphemes (
                  word_id, morpheme_id, order_index, matched_surface, span_start, span_end
                ) VALUES (?, ?, ?, ?, ?, ?);
                """,
                (word_id, mid, order_idx, surface, s, e),
            )
            counts_by_mid[mid] = counts_by_mid.get(mid, 0) + 1
            stats["total_links"] += 1
            short_zh = meaning_by_key[mkey].split("：")[-1].split("、")[0]
            bd_parts.append(f"{canon}({short_zh})")

        conn.execute(
            "UPDATE words SET root_breakdown = ? WHERE id = ?;",
            (" + ".join(bd_parts), word_id),
        )

    for mid, cnt in counts_by_mid.items():
        conn.execute("UPDATE morphemes SET word_count = ? WHERE id = ?;", (cnt, mid))
    conn.execute("DELETE FROM morphemes WHERE word_count = 0;")
    stats["active_morphemes"] = conn.execute("SELECT COUNT(*) FROM morphemes;").fetchone()[0]

    conn.commit()
    conn.close()
    return stats, compounds_out


def write_compound_dart(compounds: dict[str, list[tuple[str, str]]]) -> None:
    lines = [
        "// GENERATED BY tools/vocab_etl/apply_gemini_audit.py — DO NOT EDIT BY HAND.",
        "// Verified English compound words (e.g. butterfly -> butter + fly) for clickable tree branches.",
        "",
        "class CompoundPartSpec {",
        "  const CompoundPartSpec(this.word, this.zh);",
        "  final String word;",
        "  final String zh;",
        "}",
        "",
        "const Map<String, List<CompoundPartSpec>> verifiedCompoundMap =",
        "    <String, List<CompoundPartSpec>>{",
    ]
    for w in sorted(compounds.keys()):
        items = compounds[w]
        rendered = ", ".join(
            f"CompoundPartSpec('{pw}', '{pzh.replace(chr(39), '')}')"
            for pw, pzh in items
        )
        lines.append(f"  '{w}': <CompoundPartSpec>[{rendered}],")
    lines.append("};")
    lines.append("")
    COMPOUND_DART.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    audit = load_audit()
    print(f"Loaded {len(audit)} Gemini-audited words from {AUDIT_JSONL.name}")
    targets = [
        ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite",
        ROOT / "tools" / "vocab_etl" / "data" / "output" / "gsat_vocab_seed.sqlite",
    ]
    compounds_final: dict[str, list[tuple[str, str]]] = {}
    for db_path in targets:
        if db_path.exists():
            stats, compounds = apply_to_db(db_path, audit)
            compounds_final = compounds
            print(f"Applied to {db_path.name}: {json.dumps(stats, ensure_ascii=False)}")

    write_compound_dart(compounds_final)
    print(f"Wrote {len(compounds_final)} verified compounds to {COMPOUND_DART.name}")


if __name__ == "__main__":
    main()
