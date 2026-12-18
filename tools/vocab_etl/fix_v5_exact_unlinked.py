#!/usr/bin/env python3
"""Apply all 161 items from vocallow_v5_exact_unlinked_161.csv."""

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
CSV_PATH = Path(r"c:\Users\appy002255\Desktop\vocallow_v5_exact_unlinked_161.csv")


def get_mid(c: sqlite3.Cursor, mkey: str) -> int | None:
    row = c.execute("SELECT id FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
    return row[0] if row else None


def get_wid(c: sqlite3.Cursor, word_lower: str) -> int | None:
    row = c.execute("SELECT id FROM words WHERE word_lower=? ORDER BY gsat_level DESC, id LIMIT 1", (word_lower,)).fetchone()
    return row[0] if row else None


def link(c: sqlite3.Cursor, word_lower: str, mkey: str, surface: str) -> bool:
    wid = get_wid(c, word_lower)
    mid = get_mid(c, mkey)
    if not wid or not mid:
        return False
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

    with open(CSV_PATH, encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))

    linked = 0
    variants_removed = 0
    self_loops_removed = 0

    for r in rows:
        act = r["action"].strip()
        mkey = r["morpheme_key"].strip()
        w = r["word"].strip().lower()

        if act == "LINK_ROOT":
            # Pick best surface matching word_lower
            mid = get_mid(c, mkey)
            if not mid:
                continue
            vjson = c.execute("SELECT variants_json FROM morphemes WHERE id=?", (mid,)).fetchone()[0]
            variants = json.loads(vjson or "[]")
            surf = w
            for v in sorted(variants, key=len, reverse=True):
                if v.lower() in w:
                    surf = v.lower()
                    break
            if link(c, w, mkey, surf):
                linked += 1

        elif act == "REMOVE_BAD_VARIANT":
            row = c.execute("SELECT id, canonical_form, variants_json FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
            if not row:
                continue
            mid, canon, vjson = row
            variants = json.loads(vjson or "[]")
            new_vars = [v for v in variants if v.lower() != w]
            parts = [p for p in canon.split("/") if p.lower() != w]
            new_canon = "/".join(parts) if parts else canon
            if len(new_vars) != len(variants) or new_canon != canon:
                c.execute(
                    "UPDATE morphemes SET canonical_form=?, variants_json=? WHERE id=?",
                    (new_canon, json.dumps(new_vars, ensure_ascii=False), mid),
                )
                variants_removed += 1

        elif act == "CHECK_SELF_LOOP":
            mid = get_mid(c, mkey)
            if mid:
                c.execute("DELETE FROM word_morphemes WHERE morpheme_id=?", (mid,))
                c.execute("DELETE FROM morphemes WHERE id=?", (mid,))
                self_loops_removed += 1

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
        "linked": linked,
        "variants_removed": variants_removed,
        "self_loops_removed": self_loops_removed,
        "words": total_words,
        "morphemes": total_morphemes,
        "links": total_links,
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
