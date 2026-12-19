#!/usr/bin/env python3
"""Idempotent quality fixes for appendix words (gsat_level == 0).

Patches the bundled SQLite seed (source of gsat_vocab_web.json) and the
appendix example source file so later rebuilds keep the corrected text.
"""
from __future__ import annotations

import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
EXAMPLES_PY = ROOT / "tools" / "vocab_etl" / "appendix_examples_data.py"

ZH = {
    "north_america": "n. 北美洲",
    "south_america": "n. 南美洲",
    "saudi_arabia": "n. 沙烏地阿拉伯",
    "south_africa": "n. 南非",
    "united_states": "n. 美國，合眾國",
    "arctic_ocean": "n. 北冰洋",
    "atlantic_ocean": "n. 大西洋",
    "pacific_ocean": "n. 太平洋",
    "one_hundred": "num. 一百",
    "thirty-three": "num. 三十三",
    "twenty-fifth": "num. 第二十五",
    "twenty-first": "num. 第二十一",
    "twenty-third": "num. 第二十三",
    "twenty-three": "num. 二十三",
    "twenty-two": "num. 二十二",
    "hundredth": "num. 第一百；百分之一",
    "thousandth": "num. 第一千；千分之一",
    "millionth": "num. 第一百萬；百萬分之一",
    "two": "num. 二，兩個",
    "preposition": "n. 介系詞",
    "pronoun": "n. 代名詞",
    "judaism": "n. 猶太教；猶太教徒（Jew）",
    "taoism": "n. 道教；道教徒（Taoist）",
}

EX_ZH = {
    "hundredth": "她在所有參賽者中獲得第一百名。",
    "thousandth": "她在所有參賽者中獲得第一千名。",
    "millionth": "她在所有參賽者中獲得第一百萬名。",
    "billionth": "她在所有參賽者中獲得第十億名。",
    "two": "我們在今天的學習時段裡複習了兩個新英文單字。",
}

PHONETIC = {
    "africa": ("/ˈæfrɪkə/", "[ˈæfrəkə]"),
    "saturday": ("/ˈsætɚˌdeɪ/", None),
    "hinduism": ("/ˈhɪnduˌɪzəm/", "[ˈhɪnduˌɪzəm]"),
    "sunday": (None, "[ˈsʌnˌdi]"),
    "thursday": (None, "[ˈθɝzˌdi]"),
}

# (word_key suffix, morpheme_key, surface, start, end)
LINKS = [
    ("numbers::millionth", "root:illion", "illion", 1, 7),
    ("religions::buddhism", "suffix:-ism", "ism", 5, 8),
    ("religions::catholicism", "suffix:-ism", "ism", 8, 11),
    ("religions::hinduism", "suffix:-ism", "ism", 5, 8),
    ("religions::judaism", "suffix:-ism", "ism", 4, 7),
    ("religions::taoism", "suffix:-ism", "ism", 3, 6),
    ("pos_terms::article", "root:articul", "articl", 0, 6),
]


def key_tail(word_key: str) -> str:
    return word_key.split("::", 1)[-1]


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    conn.row_factory = sqlite3.Row
    changed = 0

    rows = conn.execute("SELECT id, word_key FROM words WHERE gsat_level=0").fetchall()
    for r in rows:
        tail = key_tail(r["word_key"])
        if tail in ZH:
            conn.execute("UPDATE words SET zh_meaning=? WHERE id=?", (ZH[tail], r["id"]))
            changed += 1
        if tail in EX_ZH:
            conn.execute("UPDATE words SET example_zh=? WHERE id=?", (EX_ZH[tail], r["id"]))
            changed += 1
        if tail in PHONETIC:
            ipa, kk = PHONETIC[tail]
            if ipa:
                conn.execute("UPDATE words SET ipa=? WHERE id=?", (ipa, r["id"]))
            if kk:
                conn.execute("UPDATE words SET kk_phonetic=? WHERE id=?", (kk, r["id"]))
            changed += 1

    conn.execute(
        "UPDATE words SET root_breakdown=? WHERE word_key='appendix:pos_terms::pronoun'",
        ("pro-(代替) + nomin(名字、命名)",),
    )

    for suffix, mkey, surface, s, e in LINKS:
        w = conn.execute("SELECT id FROM words WHERE word_key=?", (f"appendix:{suffix}",)).fetchone()
        m = conn.execute("SELECT id FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
        if not w or not m:
            print("SKIP missing", suffix, mkey)
            continue
        exists = conn.execute(
            "SELECT 1 FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (w["id"], m["id"])
        ).fetchone()
        if exists:
            continue
        max_idx = conn.execute(
            "SELECT COALESCE(MAX(order_index), -1) FROM word_morphemes WHERE word_id=?", (w["id"],)
        ).fetchone()[0]
        conn.execute(
            "INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end) "
            "VALUES (?, ?, ?, ?, ?, ?)",
            (w["id"], m["id"], max_idx + 1, surface, s, e),
        )
        changed += 1

    # Recompute morpheme word_count from links.
    conn.execute(
        "UPDATE morphemes SET word_count = ("
        "SELECT COUNT(DISTINCT wm.word_id) FROM word_morphemes wm WHERE wm.morpheme_id = morphemes.id)"
    )
    conn.commit()
    conn.close()

    if EXAMPLES_PY.exists():
        text = EXAMPLES_PY.read_text(encoding="utf-8")
        for a, b in (
            ("第一百的名", "第一百名"),
            ("第一千的名", "第一千名"),
            ("第一百萬的名", "第一百萬名"),
            ("第十億個名", "第十億名"),
            ("二個新英文單字", "兩個新英文單字"),
        ):
            text = text.replace(a, b)
        EXAMPLES_PY.write_text(text, encoding="utf-8")

    print("Appendix fixes applied, operations:", changed)


if __name__ == "__main__":
    main()
