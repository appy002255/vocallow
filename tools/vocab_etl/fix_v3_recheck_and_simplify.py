#!/usr/bin/env python3
"""Apply all fixes from vocallow_v3_recheck_bugs.csv and vocallow_v3_roots_simplify_and_dups.csv."""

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
SIMPLIFY_CSV = Path(r"c:\Users\appy002255\Desktop\vocallow_v3_roots_simplify_and_dups.csv")


def get_mid(c: sqlite3.Cursor, mkey: str) -> int | None:
    row = c.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (mkey,)).fetchone()
    return row[0] if row else None


def get_wid(c: sqlite3.Cursor, word_lower: str, gsat_level: int | None = None) -> int | None:
    if gsat_level is not None:
        row = c.execute(
            "SELECT id FROM words WHERE word_lower = ? AND gsat_level = ? ORDER BY id LIMIT 1",
            (word_lower, gsat_level),
        ).fetchone()
    else:
        row = c.execute(
            "SELECT id FROM words WHERE word_lower = ? ORDER BY gsat_level DESC, id LIMIT 1",
            (word_lower,),
        ).fetchone()
    return row[0] if row else None


def link_wid(c: sqlite3.Cursor, wid: int, word_lower: str, mkey: str, surface: str) -> None:
    mid = get_mid(c, mkey)
    if not mid:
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


def unlink_wid(c: sqlite3.Cursor, wid: int, mkey: str) -> None:
    mid = get_mid(c, mkey)
    if mid:
        c.execute("DELETE FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (wid, mid))


def delete_word_row(c: sqlite3.Cursor, wid: int) -> None:
    c.execute("DELETE FROM word_morphemes WHERE word_id=?", (wid,))
    c.execute("DELETE FROM words WHERE id=?", (wid,))


def merge_same_level_dup(c: sqlite3.Cursor, word_lower: str, level: int, new_pos: str, new_zh: str) -> None:
    rows = c.execute(
        "SELECT id FROM words WHERE word_lower = ? AND gsat_level = ? ORDER BY id",
        (word_lower, level),
    ).fetchall()
    if len(rows) < 2:
        return
    keep_id = rows[0][0]
    c.execute("UPDATE words SET pos = ?, zh_meaning = ? WHERE id = ?", (new_pos, new_zh, keep_id))
    for (dup_id,) in rows[1:]:
        for mid, oidx, surf, s, e in c.execute(
            "SELECT morpheme_id, order_index, matched_surface, span_start, span_end FROM word_morphemes WHERE word_id=?",
            (dup_id,),
        ).fetchall():
            if not c.execute("SELECT 1 FROM word_morphemes WHERE word_id=? AND morpheme_id=?", (keep_id, mid)).fetchone():
                c.execute(
                    "INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end) VALUES (?,?,?,?,?,?)",
                    (keep_id, mid, oidx, surf, s, e),
                )
        delete_word_row(c, dup_id)


def merge_morpheme(c: sqlite3.Cursor, old_key: str, new_key: str, new_canon: str | None = None) -> None:
    old_row = c.execute("SELECT id, variants_json FROM morphemes WHERE morpheme_key=?", (old_key,)).fetchone()
    new_row = c.execute("SELECT id, canonical_form, variants_json FROM morphemes WHERE morpheme_key=?", (new_key,)).fetchone()
    if not old_row or not new_row:
        return
    old_id, old_vjson = old_row
    new_id, cur_canon, new_vjson = new_row
    old_vars = json.loads(old_vjson or "[]")
    new_vars = json.loads(new_vjson or "[]")
    merged_vars = list(dict.fromkeys([*new_vars, *old_vars]))
    canon_to_set = new_canon or cur_canon
    c.execute(
        "UPDATE morphemes SET canonical_form=?, variants_json=? WHERE id=?",
        (canon_to_set, json.dumps(merged_vars, ensure_ascii=False), new_id),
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

    # =========================================================================
    # Part 1: vocallow_v3_recheck_bugs.csv
    # =========================================================================
    # Cross-level disambiguation
    c.execute(
        "UPDATE words SET zh_meaning = '[n.] 文章；物品；條款' WHERE word_lower = 'article' AND gsat_level = 2"
    )
    c.execute(
        "UPDATE words SET zh_meaning = '[n.] 彈簧；泉水；[v.] 跳躍，湧現' WHERE word_lower = 'spring' AND gsat_level = 1"
    )
    c.execute(
        "UPDATE words SET zh_meaning = '[n.] 行軍，遊行；[v.] 行進，遊行' WHERE word_lower = 'march' AND gsat_level = 3"
    )
    c.execute(
        "UPDATE words SET zh_meaning = '[n.] 三分之一' WHERE word_lower = 'third' AND gsat_level = 1"
    )
    c.execute(
        "UPDATE words SET zh_meaning = '[n.] 秒；第二名；[adj.] 次要的；[adv.] 其次' WHERE word_lower = 'second' AND gsat_level = 1"
    )
    c.execute(
        "UPDATE words SET zh_meaning = '[adv.] 首先；起初；[adj.] 首要的；[n.] 開始' WHERE word_lower = 'first' AND gsat_level = 1"
    )
    med3 = get_wid(c, "medium", 3)
    if med3:
        link_wid(c, med3, "medium", "root:medi", "medi")

    # Same-level duplicates
    merge_same_level_dup(c, "backward", 2, "adj./adv.", "[adj.] 向後的；落後的；[adv.] 向後地；倒著")
    merge_same_level_dup(c, "forward", 2, "adj./adv./n./v.", "[adj.] 向前的；前部的；[adv.] 向前地；往前方；[v.] 轉寄，促進")
    merge_same_level_dup(c, "content", 4, "n./adj./v.", "[n.] 內容，目錄；[adj.] 滿足的，滿意的；[v.] 使滿足")
    merge_same_level_dup(c, "downward", 5, "adj./adv.", "[adj.] 向下的；[adv.] 向下地")
    merge_same_level_dup(c, "outward", 6, "adj./adv.", "[adj.] 向外的，表面的；[adv.] 向外，在外")
    merge_same_level_dup(c, "upward", 6, "adj./adv.", "[adj.] 向上的；[adv.] 向上地")
    upw = get_wid(c, "upward", 6)
    if upw:
        link_wid(c, upw, "upward", "prefix:up-", "up")
        link_wid(c, upw, "upward", "suffix:-ward", "ward")

    # WRONG_DECOMP & MISMATCH in recheck_bugs
    c.execute("UPDATE words SET root_breakdown = NULL WHERE word_lower IN ('about', 'former')")
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'extreme'",
        ("ex-(向外) + -trēmus(拉丁文最高級後綴，整體表示「最外端的」)",),
    )

    # curious: merge root:curious -> root:cur, fix surface
    merge_morpheme(c, "root:curious", "root:cur")
    cur_wid = get_wid(c, "curious", 2)
    if cur_wid:
        cur_mid = get_mid(c, "root:cur")
        ous_mid = get_mid(c, "suffix:-ous")
        if cur_mid:
            c.execute("UPDATE word_morphemes SET matched_surface='cur', span_start=0, span_end=3 WHERE word_id=? AND morpheme_id=?", (cur_wid, cur_mid))
        if ous_mid:
            c.execute("UPDATE word_morphemes SET matched_surface='ious', span_start=3, span_end=7 WHERE word_id=? AND morpheme_id=?", (cur_wid, ous_mid))

    # lantern: root:lumplamp -> root:lamp
    c.execute(
        """
        UPDATE morphemes
        SET morpheme_key='root:lamp', canonical_form='lamp', variants_json='["lamp","lanter"]',
            meaning_zh='燈；發光', meaning_en='lamp, torch', origin='Greek lampter / Latin laterna',
            memory_tip='lamp（燈）與 lantern（燈籠）皆源自希臘文「發光、火炬」。'
        WHERE morpheme_key='root:lumplamp'
        """
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'lantern'",
        ("lamp(燈，源自拉丁文 laterna / 希臘文 lampter)",),
    )

    # salty: align with STEM:salt+suffix:-y
    salty_wid = get_wid(c, "salty", 2)
    if salty_wid:
        unlink_wid(c, salty_wid, "root:sal")
    c.execute("UPDATE words SET root_breakdown = ? WHERE word_lower = 'salty'", ("salt(鹽) + -y(充滿…的)",))

    # industrial: align with STEM:industry+suffix:-al
    ind_wid = get_wid(c, "industrial", 3)
    if ind_wid:
        unlink_wid(c, ind_wid, "prefix:in_into-")
        unlink_wid(c, ind_wid, "root:struct")
    c.execute("UPDATE words SET root_breakdown = ? WHERE word_lower = 'industrial'", ("industry(工業) + -al(屬於…的)",))

    # scary: root:scar -> root:scare
    c.execute(
        """
        UPDATE morphemes
        SET morpheme_key='root:scare', canonical_form='scare', variants_json='["scare","scar"]',
            meaning_zh='驚嚇', meaning_en='frighten', origin='Old Norse skirra',
            memory_tip='scare（驚嚇）加上 -y 變成 scary（令人害怕的），注意與「傷疤 scar」無關。'
        WHERE morpheme_key='root:scar'
        """
    )
    c.execute("UPDATE words SET root_breakdown = ? WHERE word_lower = 'scary'", ("scare(驚嚇) + -y(充滿…的)",))

    # surround, architecture, cognitive, emission, presidential, preach, simultaneous
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'surround'",
        ("super-(超越) + und(波浪、淹沒；受 round 影響變形)",),
    )
    sig_wid = get_wid(c, "significance", 4)
    if sig_wid:
        link_wid(c, sig_wid, "significance", "root:fac", "fic")
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'architecture'",
        ("archi(主要的) + tect(建造) + -ure(行為/學科)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'cognitive'",
        ("co-(共同/加強) + not/cogn/gnos(知道) + -ive/-ative(具有…傾向的)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'emission'",
        ("e-(向外) + mit/miss(送) + -tion/-sion(行為)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'presidential'",
        ("preside(主持) + -ent(人，president) + -ial(屬於…的)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'preach'",
        ("pre-(在…之前，源自拉丁文 praedicare 公開宣講) + dic/dict(說，經古法文音變)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'simultaneous'",
        ("simul(同時) + -taneous(形容詞)",),
    )

    # =========================================================================
    # Part 2: vocallow_v3_roots_simplify_and_dups.csv
    # =========================================================================
    # Explicit duplicate root merges
    dup_merges = [
        ("root:ager", "root:agri", "ager/agri"),
        ("root:archi", "root:arch", "arch/archi"),
        ("root:base", "root:bas", "bas/base"),
        ("root:blem", "root:bol", "bol/blem"),
        ("root:concil", "root:cil", "cil/concil"),
        ("root:cli", "root:clin", "clin/cline/cli/clim"),
        ("root:clim", "root:clin", "clin/cline/cli/clim"),
        ("root:cre", "root:creat", "cre/creat"),
        ("root:cret", "root:crease", "crease/cret/cruit"),
        ("root:cruit", "root:crease", "crease/cret/cruit"),
        ("root:dare", "root:dat", "dat/dit/dare"),
        ("root:dit", "root:dat", "dat/dit/dare"),
        ("root:discipl", "root:discip", "discip/discipl"),
        ("root:doub", "root:dub", "dub/doub"),
        ("root:educat", "root:duc", "duc/duct"),
        ("root:elig", "root:leg", "leg/lect/lig"),
        ("root:energ", "root:erg", "erg/energ"),
        ("root:ent", "root:ess", "ess/ent"),
        ("root:amin", "root:examin", "examin/amin"),
        ("root:forc", "root:fort", "fort/forc"),
        ("root:gnar", "root:gn", None),
        ("root:hibit", "root:hab", "hab/hav/habit/hib/hibit"),
        ("root:hesit", "root:here", "here/hesit"),
        ("root:host", "root:hospit", None),
        ("root:insula", "root:isol", "isol/insul/insula"),
        ("root:legitim", "root:leg_law", "leg/lex/legis"),
        ("root:locat", "root:loc", "loc/locat"),
        ("root:lot", "root:lut", "lut/lav/lot"),
        ("root:lustr", "root:lum", "luc/lum/lus/lustr"),
        ("root:lyze", "root:lys", "lys/lyz/lyze"),
        ("root:majest", "root:magn", "magn/maj/max"),
        ("root:mess", "root:mit", "mit/miss/mess"),
        ("root:ministr", "root:minister", "minister/ministr"),
        ("root:negoti", "root:neg", None),
        ("root:olere", "root:ol", "ol/olesc"),
        ("root:per_cmd", "root:par", "par/per"),
        ("root:pus", "root:ped", "ped/pod/pus"),
        ("root:punct", "root:point", "point/punct"),
        ("root:raz", "root:ras", "ras/raz"),
        ("root:reas", "root:rat", "rat/reas"),
        ("root:regul", "root:rect", "rect/reg/regul"),
        ("root:salire", "root:sult", "sult/sal/sault"),
        ("root:salv", "root:salu", "salu/salv"),
        ("root:seg", "root:sect", "sec/sect/seg"),
        ("root:suit", "root:sequ", "sequ/secut/su/suit"),
        ("root:sire", "root:sider", "sider/sire"),
        ("root:spise", "root:spect", "spec/spect/spic/spise"),
        ("root:tack", "root:tach", "tach/tack"),
        ("root:tel", "root:text", "text/tel"),
        ("root:theos", "root:theo", "theo/theos/thus"),
        ("root:treasur", "root:thesaur", "treasure/thesaur"),
        ("root:torqu", "root:tort", "tort/torqu"),
        ("root:trait", "root:tract", "tract/tray/trait"),
    ]
    for old_k, new_k, new_c in dup_merges:
        merge_morpheme(c, old_k, new_k, new_c)

    # Rename colliding canonical_forms
    c.execute("UPDATE morphemes SET canonical_form='fama' WHERE morpheme_key='root:fama'")
    c.execute("UPDATE morphemes SET canonical_form='libra' WHERE morpheme_key='root:libra'")

    # Move political, politician from root:pol -> root:polit
    for pw, psurf in [("political", "polit"), ("politician", "polit")]:
        pwid = get_wid(c, pw)
        if pwid:
            unlink_wid(c, pwid, "root:pol")
            link_wid(c, pwid, pw, "root:polit", psurf)

    # Apply SAFE / FIX MODERN_WORD_SIMPLIFY from CSV (skipping DO_NOT_SIMPLIFY)
    with open(SIMPLIFY_CSV, encoding="utf-8-sig") as f:
        srows = list(csv.DictReader(f))
    for r in srows:
        if r["項目"] != "MODERN_WORD_SIMPLIFY":
            continue
        target = r["建議目標/現代單字"].strip()
        if "DO_NOT_SIMPLIFY" in target:
            continue
        mkey = r["morpheme_key"].strip()
        # Extract clean modern word from e.g. "SAFE->poor (或 poverty)" or "FIX->shine" or "academy"
        clean_target = re.sub(r"^(SAFE|FIX)->", "", target).split("(")[0].split("/")[0].strip()
        if not clean_target:
            continue
        if mkey == "root:shin":
            c.execute("UPDATE morphemes SET morpheme_key='root:shine' WHERE morpheme_key='root:shin'")
            mkey = "root:shine"
        row = c.execute("SELECT id, variants_json FROM morphemes WHERE morpheme_key=?", (mkey,)).fetchone()
        if row:
            mid, vjson = row
            vars_list = json.loads(vjson or "[]")
            if clean_target not in vars_list:
                vars_list.insert(0, clean_target)
            c.execute(
                "UPDATE morphemes SET canonical_form=?, variants_json=? WHERE id=?",
                (clean_target, json.dumps(vars_list, ensure_ascii=False), mid),
            )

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

    print(json.dumps({"words": total_words, "morphemes": total_morphemes, "links": total_links}, ensure_ascii=False))


if __name__ == "__main__":
    main()
