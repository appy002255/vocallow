#!/usr/bin/env python3
"""Restore 4 productive roots and apply valid LINK_EXISTING entries from vocallow_v5_rootless_review.csv."""

from __future__ import annotations

import csv
import json
import re
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "vocab_etl"))
import lint_morphemes as lm

DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
MANIFEST_PATH = ROOT / "tools" / "vocab_etl" / "data" / "output" / "seed_manifest.json"
WORD_DECOMP_DART = ROOT / "app" / "lib" / "utils" / "word_decomposition.dart"
CSV_PATH = Path(r"c:\Users\appy002255\Desktop\vocallow_v5_rootless_review.csv")

SKIP_WORDS = {
    "family", "missing", "recent", "mirror", "scissors", "theory", "reward", "stress",
    "ambassador", "better", "letter", "liver", "tower", "afraid", "dinner", "later",
    "tender", "behave", "recover", "hostage", "costume", "engineer", "expertise", "former",
}

SKIP_PAIRS = {
    ("adjust", "root:jud"),
}


def ensure_morpheme(
    c: sqlite3.Cursor,
    mkey: str,
    mtype: str,
    canonical: str,
    variants: list[str],
    mzh: str,
    men: str,
    orig: str,
    tip: str,
) -> int:
    row = c.execute("SELECT id FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
    vjson = json.dumps(variants, ensure_ascii=False)
    if row:
        c.execute(
            "UPDATE morphemes SET type=?, canonical_form=?, variants_json=?, meaning_zh=?, meaning_en=?, origin=?, memory_tip=? WHERE id=?",
            (mtype, canonical, vjson, mzh, men, orig, tip, row[0]),
        )
        return row[0]
    c.execute(
        "INSERT INTO morphemes (morpheme_key, type, canonical_form, variants_json, meaning_zh, meaning_en, origin, memory_tip, word_count) VALUES (?,?,?,?,?,?,?,?,0)",
        (mtype, canonical, vjson, mzh, men, orig, tip) if False else (mkey, mtype, canonical, vjson, mzh, men, orig, tip),
    )
    return int(c.lastrowid)


def link(c: sqlite3.Cursor, word_lower: str, mkey: str, surface: str) -> bool:
    if (word_lower, mkey) in lm.FALSE_FRIEND_DB_BAN or (word_lower, mkey) in SKIP_PAIRS:
        return False
    if word_lower in SKIP_WORDS:
        return False
    wrow = c.execute("SELECT id FROM words WHERE word_lower=? ORDER BY gsat_level DESC, id LIMIT 1", (word_lower,)).fetchone()
    mrow = c.execute("SELECT id FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
    if not wrow or not mrow:
        return False
    wid, mid = wrow[0], mrow[0]
    if c.execute("SELECT 1 FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (wid, mid)).fetchone():
        return False
    max_idx = c.execute("SELECT COALESCE(MAX(order_index), -1) FROM word_morphemes WHERE word_id=?", (wid,)).fetchone()[0]
    idx = word_lower.find(surface.lower())
    s = idx if idx >= 0 else 0
    e = s + len(surface) if idx >= 0 else 0
    c.execute(
        "INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end) VALUES (?,?,?,?,?,?)",
        (wid, mid, max_idx + 1, surface, s, e),
    )
    return True


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    c = conn.cursor()

    # 1. Restore 4 productive roots with multi-word GSAT families
    restored_specs = [
        (
            "root:camp", "root", "camp", ["camp", "champ"],
            "田野；營地", "field, camp", "Latin campus",
            "camp（營地）、campus（校園空地）、campaign（原指田野戰役）與 championship（冠軍賽）皆源自拉丁文 campus。",
            [("camp", "camp"), ("campaign", "camp"), ("campus", "camp"), ("championship", "champ")],
        ),
        (
            "root:plain", "root", "plain/plan", ["plain", "plan", "pian"],
            "平坦；清楚", "flat, level, clear", "Latin plānus",
            "plain（平坦/清楚的）、plan（平面圖/計畫）、piano（義大利文輕重音/平順）與 explanation（把道理攤平說清楚）同源。",
            [("plain", "plain"), ("plan", "plan"), ("piano", "pian"), ("pianist", "pian"), ("explanation", "plan")],
        ),
        (
            "root:card_paper", "root", "card/chart", ["card", "chart"],
            "紙片；圖表", "paper, chart", "Greek khartēs / Latin charta",
            "card（卡片）、cardboard（硬紙板）與 chart（圖表）皆源自拉丁文 charta（紙張）。",
            [("card", "card"), ("chart", "chart"), ("cardboard", "card")],
        ),
        (
            "root:scare", "root", "scare", ["scare"],
            "驚嚇", "frighten", "Old Norse skirra",
            "scare（驚嚇）、scared（害怕的）與 scary（令人害怕的）同源，注意與「傷疤 scar」無關。",
            [("scare", "scare"), ("scared", "scare"), ("scary", "scar")],
        ),
    ]
    restored_links = 0
    for mkey, mt, can, vars_list, mzh, men, orig, tip, pairs in restored_specs:
        ensure_morpheme(c, mkey, mt, can, vars_list, mzh, men, orig, tip)
        for w, surf in pairs:
            if link(c, w, mkey, surf):
                restored_links += 1

    # 2. Apply LINK_EXISTING from vocallow_v5_rootless_review.csv (skip missing roots)
    existing_morphemes: dict[str, list[str]] = {}
    for mk, vjson in c.execute("SELECT morpheme_key, variants_json FROM morphemes").fetchall():
        existing_morphemes[mk] = json.loads(vjson or "[]")

    with open(CSV_PATH, encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))

    applied = 0
    skipped_missing = 0
    skipped_other = 0
    for r in rows:
        if r["action"].strip() != "LINK_EXISTING":
            continue
        w = r["word"].strip().lower()
        mkey = r["suggested_root"].strip()
        if mkey not in existing_morphemes:
            skipped_missing += 1
            continue
        variants = existing_morphemes[mkey]
        surf = w
        for v in sorted(variants, key=len, reverse=True):
            if v.lower() in w:
                surf = v.lower()
                break
        if link(c, w, mkey, surf):
            applied += 1
        else:
            skipped_other += 1

    # Recompute word_count & update seed_manifest.json + word_decomposition.dart
    c.execute(
        """
        UPDATE morphemes
        SET word_count = (
            SELECT COUNT(DISTINCT word_id)
            FROM word_morphemes
            WHERE word_morphemes.morpheme_id = morphemes.id
        )
        """
    )
    total_words = c.execute("SELECT COUNT(*) FROM words").fetchone()[0]
    total_morphemes = c.execute("SELECT COUNT(*) FROM morphemes").fetchone()[0]
    total_links = c.execute("SELECT COUNT(*) FROM word_morphemes").fetchone()[0]
    conn.commit()
    conn.close()

    if MANIFEST_PATH.exists():
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
        if isinstance(manifest.get("stats"), dict):
            manifest["stats"]["total_words"] = total_words
            manifest["stats"]["morphemes"] = total_morphemes
        manifest["total_words"] = total_words
        manifest["total_morphemes"] = total_morphemes
        manifest["total_word_morphemes"] = total_links
        MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    if WORD_DECOMP_DART.exists():
        txt = WORD_DECOMP_DART.read_text(encoding="utf-8")
        txt_new = re.sub(r"\b\d+-morpheme catalog\b", f"{total_morphemes}-morpheme catalog", txt)
        if txt_new != txt:
            WORD_DECOMP_DART.write_text(txt_new, encoding="utf-8")

    print(json.dumps({
        "restored_links": restored_links,
        "applied_link_existing": applied,
        "skipped_missing_root": skipped_missing,
        "skipped_existing_or_guarded": skipped_other,
        "words": total_words,
        "morphemes": total_morphemes,
        "links": total_links,
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
