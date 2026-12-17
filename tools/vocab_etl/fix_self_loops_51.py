#!/usr/bin/env python3
"""Apply all 51 self-loop root actions from vocallow_self_loop_51_actions.csv."""

from __future__ import annotations

import csv
import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
MANIFEST_PATH = ROOT / "tools" / "vocab_etl" / "data" / "output" / "seed_manifest.json"
WORD_DECOMP_DART = ROOT / "app" / "lib" / "utils" / "word_decomposition.dart"
CSV_PATH = Path(r"c:\Users\appy002255\Desktop\vocallow_self_loop_51_actions.csv")


def get_mid(c: sqlite3.Cursor, mkey: str) -> int | None:
    row = c.execute("SELECT id FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
    return row[0] if row else None


def get_wid(c: sqlite3.Cursor, word_lower: str) -> int | None:
    row = c.execute("SELECT id FROM words WHERE word_lower=? ORDER BY gsat_level DESC, id LIMIT 1", (word_lower,)).fetchone()
    return row[0] if row else None


def link(c: sqlite3.Cursor, word_lower: str, mkey: str, surface: str) -> None:
    wid = get_wid(c, word_lower)
    mid = get_mid(c, mkey)
    if not wid or not mid:
        return
    if c.execute("SELECT 1 FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (wid, mid)).fetchone():
        return
    max_idx = c.execute("SELECT COALESCE(MAX(order_index), -1) FROM word_morphemes WHERE word_id=?", (wid,)).fetchone()[0]
    idx = word_lower.find(surface.lower())
    s = idx if idx >= 0 else 0
    e = s + len(surface) if idx >= 0 else 0
    c.execute(
        "INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end) VALUES (?,?,?,?,?,?)",
        (wid, mid, max_idx + 1, surface, s, e),
    )


def merge_morpheme(c: sqlite3.Cursor, old_key: str, new_key: str, new_canon: str | None = None) -> None:
    old_row = c.execute("SELECT id, variants_json FROM morphemes WHERE morpheme_key=?", (old_key,)).fetchone()
    new_row = c.execute("SELECT id, canonical_form, variants_json FROM morphemes WHERE morpheme_key=?", (new_key,)).fetchone()
    if not old_row or not new_row:
        return
    old_id, old_vjson = old_row
    new_id, cur_canon, new_vjson = new_row
    merged_vars = list(dict.fromkeys([*json.loads(new_vjson or "[]"), *json.loads(old_vjson or "[]")]))
    c.execute(
        "UPDATE morphemes SET canonical_form=?, variants_json=? WHERE id=?",
        (new_canon or cur_canon, json.dumps(merged_vars, ensure_ascii=False), new_id),
    )
    for wid, oidx, surf, s, e in c.execute(
        "SELECT word_id, order_index, matched_surface, span_start, span_end FROM word_morphemes WHERE morpheme_id=?",
        (old_id,),
    ).fetchall():
        if not c.execute("SELECT 1 FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (wid, new_id)).fetchone():
            c.execute(
                "INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end) VALUES (?,?,?,?,?,?)",
                (wid, new_id, oidx, surf, s, e),
            )
    c.execute("DELETE FROM word_morphemes WHERE morpheme_id=?", (old_id,))
    c.execute("DELETE FROM morphemes WHERE id=?", (old_id,))


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    c = conn.cursor()

    # 1. Merge 2 roots into existing families
    merge_morpheme(c, "root:redere", "root:dat", "dat/dit/dare")
    merge_morpheme(c, "root:veterin", "root:vetus", "vet/veter")

    # 2. Link 5 cognate pairs so those roots form real 2-word families
    cognate_links = [
        ("adolescent", "root:adolesc", "adolesc"),
        ("necessary", "root:necess", "necess"),
        ("pessimistic", "root:pessim", "pessim"),
        ("strengthen", "root:streng", "streng"),
        ("volunteer", "root:volunt", "volunt"),
    ]
    for w, mk, surf in cognate_links:
        link(c, w, mk, surf)

    # 3. Remove the 43 single-word self-loop roots (UI clutter, no family)
    with open(CSV_PATH, encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))
    removed = 0
    for r in rows:
        if r["處理方式"].strip() == "UI隱藏或移除":
            mk = r["morpheme_key"].strip()
            mid = get_mid(c, mk)
            if mid:
                c.execute("DELETE FROM word_morphemes WHERE morpheme_id=?", (mid,))
                c.execute("DELETE FROM morphemes WHERE id=?", (mid,))
                removed += 1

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

    print(json.dumps({"removed": removed, "words": total_words, "morphemes": total_morphemes, "links": total_links}, ensure_ascii=False))


if __name__ == "__main__":
    main()
