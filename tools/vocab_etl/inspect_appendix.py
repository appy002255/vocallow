#!/usr/bin/env python3
"""Apply appendix (gsat_level == 0) quality fixes and inspect results."""
from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    conn.row_factory = sqlite3.Row

    # Inspect target morphemes
    for mk in ("root:illion", "suffix:-ism", "root:articul", "root:nov"):
        m = conn.execute("SELECT id, morpheme_key, type, canonical_form, word_count FROM morphemes WHERE morpheme_key=?", (mk,)).fetchone()
        print("MORPHEME:", dict(m) if m else f"MISSING {mk}")

    # Inspect target appendix words
    targets = [
        "hundredth", "thousandth", "millionth", "billionth", "two",
        "North America", "South America", "Saudi Arabia", "South Africa", "United States",
        "Arctic Ocean", "Atlantic Ocean", "Pacific Ocean",
        "one hundred", "thirty-three", "twenty-fifth", "twenty-first", "twenty-third", "twenty-three", "twenty-two",
        "preposition", "pronoun", "Judaism", "Taoism", "Buddhism", "Catholicism", "Hinduism",
        "Africa", "Saturday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Sunday",
        "article", "November",
    ]
    rows = conn.execute(
        "SELECT id, word_key, word, pos, zh_meaning, ipa, kk_phonetic, tts_text, example_en, example_zh, root_breakdown, appendix_category "
        "FROM words WHERE gsat_level=0 ORDER BY appendix_category, word_lower"
    ).fetchall()
    print(f"\nTotal appendix rows: {len(rows)}")
    for r in rows:
        w = r["word"]
        wl = w.lower()
        if any(wl == t.lower() or wl.startswith(t.lower() + "/") for t in targets):
            m_rows = conn.execute(
                "SELECT m.morpheme_key, wm.order_index, wm.matched_surface, wm.span_start, wm.span_end "
                "FROM word_morphemes wm JOIN morphemes m ON m.id=wm.morpheme_id "
                "WHERE wm.word_id=? ORDER BY wm.order_index",
                (r["id"],),
            ).fetchall()
            ms = [f"{m['morpheme_key']}({m['matched_surface']}:{m['span_start']}-{m['span_end']})" for m in m_rows]
            print(
                f"{r['word_key']} | {w} | pos={r['pos']} | zh={r['zh_meaning']} | "
                f"ipa={r['ipa']} | kk={r['kk_phonetic']} | bd={r['root_breakdown']} | "
                f"ex_zh={r['example_zh']} | m={ms}"
            )

    conn.close()


if __name__ == "__main__":
    main()
