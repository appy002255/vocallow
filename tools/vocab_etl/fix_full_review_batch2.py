#!/usr/bin/env python3
"""Apply MISMATCH (88) and MISSING_ROOT (304) fixes from vocallow_full_6166_review.csv."""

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

CSV_PATH = Path(r"c:\Users\appy002255\Desktop\vocallow_full_6166_review.csv")
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
MANIFEST_PATH = ROOT / "tools" / "vocab_etl" / "data" / "output" / "seed_manifest.json"

MS_FLEX = re.compile(r"ms\s*(?:=|補上|改為|補為|為|維持)?\s*\[([^\]]*)\]")
BD_FLEX = re.compile(r"bd\s*(?:=|補上|改為|補為|為)?\s*\[([^\]]*)\]")
PAIR_RE = re.compile(r"([a-z]+:[^,\(\]]+)\(([^)]*)\)")
CJK_RE = re.compile(r"[\u4e00-\u9fff]")


def get_mid(c: sqlite3.Cursor, mkey: str) -> int | None:
    row = c.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (mkey,)).fetchone()
    return row[0] if row else None


def get_wid(c: sqlite3.Cursor, word_lower: str) -> int | None:
    row = c.execute("SELECT id FROM words WHERE word_lower = ?", (word_lower,)).fetchone()
    return row[0] if row else None


def link(c: sqlite3.Cursor, word_lower: str, mkey: str, surface: str, order_index: int | None = None) -> bool:
    if mkey == "root:est":
        mkey = "root:ess"
    if (word_lower, mkey) in lm.FALSE_FRIEND_DB_BAN:
        return False
    # Check assimilation rule before linking prefix
    if mkey.startswith("prefix:"):
        s_low = surface.lower()
        allowed = lm.ASSIMILATION_RULES.get(s_low)
        if allowed and word_lower.startswith(s_low) and len(word_lower) > len(s_low):
            if word_lower[len(s_low)] not in allowed:
                return False
    wid = get_wid(c, word_lower)
    mid = get_mid(c, mkey)
    if not wid or not mid:
        return False
    exists = c.execute(
        "SELECT 1 FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?",
        (wid, mid),
    ).fetchone()
    if exists:
        return False
    if order_index is None:
        max_idx = c.execute(
            "SELECT COALESCE(MAX(order_index), -1) FROM word_morphemes WHERE word_id = ?",
            (wid,),
        ).fetchone()[0]
        order_index = max_idx + 1
    idx = word_lower.find(surface.lower())
    s = idx if idx >= 0 else 0
    e = s + len(surface) if idx >= 0 else 0
    c.execute(
        """
        INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end)
        VALUES (?, ?, ?, ?, ?, ?)
        """,
        (wid, mid, order_index, surface, s, e),
    )
    return True


def is_valid_bd(bd: str) -> bool:
    bd = bd.strip()
    if not bd or not lm.has_balanced_parens(bd):
        return False
    for seg in lm.split_top_level_plus(bd):
        if "(" not in seg or not seg.endswith(")") or not CJK_RE.search(seg):
            return False
    return True


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    c = conn.cursor()

    # 1. Unify root:est -> root:ess
    est_id = get_mid(c, "root:est")
    ess_id = get_mid(c, "root:ess")
    if est_id and ess_id:
        for wid, oidx, surf, s, e in c.execute(
            "SELECT word_id, order_index, matched_surface, span_start, span_end FROM word_morphemes WHERE morpheme_id=?",
            (est_id,),
        ).fetchall():
            if not c.execute("SELECT 1 FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (wid, ess_id)).fetchone():
                c.execute(
                    "INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end) VALUES (?,?,?,?,?,?)",
                    (wid, ess_id, oidx, surf, s, e),
                )
        c.execute("DELETE FROM word_morphemes WHERE morpheme_id=?", (est_id,))
        c.execute("DELETE FROM morphemes WHERE id=?", (est_id,))

    with open(CSV_PATH, encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))

    ms_updated = 0
    bd_updated = 0

    for r in rows:
        cat = r["錯誤類別"]
        if cat not in ("MISMATCH", "MISSING_ROOT"):
            continue
        w = r["單字"].strip().lower()
        sug = r["建議修改"]

        m_ms = MS_FLEX.search(sug)
        if m_ms:
            pairs = [(mk.strip(), surf.strip()) for mk, surf in PAIR_RE.findall(m_ms.group(1))]
            if pairs:
                wid = get_wid(c, w)
                if wid:
                    if cat == "MISMATCH":
                        c.execute("DELETE FROM word_morphemes WHERE word_id=?", (wid,))
                    for idx, (mk, surf) in enumerate(pairs):
                        link(c, w, mk, surf, order_index=idx if cat == "MISMATCH" else None)
                    ms_updated += 1

        m_bd = BD_FLEX.search(sug)
        if m_bd:
            bd = m_bd.group(1).strip()
            if is_valid_bd(bd):
                c.execute("UPDATE words SET root_breakdown=? WHERE word_lower=?", (bd, w))
                bd_updated += 1

    # Explicit handling for remaining text-only MISMATCH rows
    # avoid: switch prefix:a- -> prefix:ex-
    avoid_wid = get_wid(c, "avoid")
    a_mid = get_mid(c, "prefix:a-")
    if avoid_wid and a_mid:
        c.execute("DELETE FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (avoid_wid, a_mid))
        link(c, "avoid", "prefix:ex-", "a")
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='avoid'", ("ex-/a-(離開) + void/vac(空)",))

    # instance & presence: add suffix:-ance
    link(c, "instance", "suffix:-ance", "ce")
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='instance'", ("in-/im-(向內) + sist/sta/stat/stit(站立) + -ance/-ence(狀態)",))
    link(c, "presence", "suffix:-ance", "ence")
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='presence'", ("pre-(在…之前) + ess/sent(存在) + -ance/-ence(狀態)",))

    # accuracy: add prefix:ad-(ac)
    link(c, "accuracy", "prefix:ad-", "ac")

    # appreciation: bd
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='appreciation'", ("ad-(朝向) + prec/pret(價值、價格) + -iate(動詞) + -tion/-sion(行為)",))

    # chemistry: add suffix:-ry
    link(c, "chemistry", "suffix:-ry", "ry")

    # sympathetic: ensure suffix:-etic(etic) instead of suffix:-ic
    sym_wid = get_wid(c, "sympathetic")
    ic_mid = get_mid(c, "suffix:-ic")
    if sym_wid and ic_mid:
        c.execute("DELETE FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (sym_wid, ic_mid))
    link(c, "sympathetic", "suffix:-etic", "etic")

    # Recompute word_count & update seed_manifest.json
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

    print(json.dumps({
        "ms_updated": ms_updated,
        "bd_updated": bd_updated,
        "words": total_words,
        "morphemes": total_morphemes,
        "links": total_links,
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
