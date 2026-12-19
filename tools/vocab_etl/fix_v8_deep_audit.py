#!/usr/bin/env python3
"""Apply HIGH and MEDIUM morphemes_meta & word_morphemes fixes from vocallow_v8_deep_audit.csv."""

from __future__ import annotations

import csv
import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
CSV_PATH = Path(r"c:\Users\appy002255\Desktop\vocallow_v8_deep_audit.csv")


def unlink(c: sqlite3.Cursor, word_lower: str, mkey: str) -> None:
    wrow = c.execute("SELECT id FROM words WHERE word_lower=? ORDER BY gsat_level DESC, id LIMIT 1", (word_lower,)).fetchone()
    mrow = c.execute("SELECT id FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
    if wrow and mrow:
        c.execute("DELETE FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (wrow[0], mrow[0]))


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    c = conn.cursor()

    with open(CSV_PATH, encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))

    meta_updated = 0
    for r in rows:
        if r["source_file"] != "morphemes_meta":
            continue
        if r["severity"] not in ("HIGH", "MEDIUM"):
            continue
        target = r["target"].strip()
        sug = r["suggestion"].strip()
        if "[" not in target or not target.endswith("]"):
            continue
        mkey, field_part = target.split("[", 1)
        mkey = mkey.strip()
        field = field_part[:-1].strip()
        if field == "variants":
            vlist = [v.strip() for v in sug.split(",") if v.strip()]
            c.execute("UPDATE morphemes SET variants_json=? WHERE morpheme_key=?", (json.dumps(vlist, ensure_ascii=False), mkey))
            meta_updated += c.rowcount
        elif field in ("origin", "memory_tip", "meaning_zh"):
            c.execute(f"UPDATE morphemes SET {field}=? WHERE morpheme_key=?", (sug, mkey))
            meta_updated += c.rowcount

    # word_morphemes HIGH (5 false cognates)
    unlink(c, "ecosystem", "root:econom")
    unlink(c, "march", "root:mars")
    unlink(c, "muse", "root:muse")
    unlink(c, "river", "root:riv")
    unlink(c, "vice", "root:vic")

    # Recompute word_count & remove any zero-word orphans (e.g. root:muse if it dropped to 0)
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
    orphans = [r[0] for r in c.execute("SELECT morpheme_key FROM morphemes WHERE word_count = 0").fetchall()]
    c.execute("DELETE FROM morphemes WHERE word_count = 0")

    total_words = c.execute("SELECT COUNT(*) FROM words").fetchone()[0]
    total_morphemes = c.execute("SELECT COUNT(*) FROM morphemes").fetchone()[0]
    total_links = c.execute("SELECT COUNT(*) FROM word_morphemes").fetchone()[0]
    conn.commit()
    conn.close()

    # Sync seed_manifest.json
    manifest_path = ROOT / "tools" / "vocab_etl" / "data" / "output" / "seed_manifest.json"
    if manifest_path.exists():
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        if isinstance(manifest.get("stats"), dict):
            manifest["stats"]["total_words"] = total_words
            manifest["stats"]["morphemes"] = total_morphemes
        manifest["total_words"] = total_words
        manifest["total_morphemes"] = total_morphemes
        manifest["total_word_morphemes"] = total_links
        manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(json.dumps({
        "meta_updated": meta_updated,
        "deleted_orphans": orphans,
        "words": total_words,
        "morphemes": total_morphemes,
        "links": total_links,
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
