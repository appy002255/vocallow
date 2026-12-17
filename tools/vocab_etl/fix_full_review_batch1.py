#!/usr/bin/env python3
"""Apply all WRONG_DECOMP (35) and BAD_TEXT (52) fixes from vocallow_full_6166_review.csv."""

from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
MANIFEST_PATH = ROOT / "tools" / "vocab_etl" / "data" / "output" / "seed_manifest.json"


def get_mid(c: sqlite3.Cursor, mkey: str) -> int | None:
    row = c.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (mkey,)).fetchone()
    return row[0] if row else None


def get_wid(c: sqlite3.Cursor, word_lower: str) -> int | None:
    row = c.execute("SELECT id FROM words WHERE word_lower = ?", (word_lower,)).fetchone()
    return row[0] if row else None


def unlink(c: sqlite3.Cursor, word_lower: str, mkey: str) -> None:
    wid = get_wid(c, word_lower)
    mid = get_mid(c, mkey)
    if wid and mid:
        c.execute("DELETE FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?", (wid, mid))


def clear_links(c: sqlite3.Cursor, word_lower: str) -> None:
    wid = get_wid(c, word_lower)
    if wid:
        c.execute("DELETE FROM word_morphemes WHERE word_id = ?", (wid,))


def link(c: sqlite3.Cursor, word_lower: str, mkey: str, surface: str) -> None:
    wid = get_wid(c, word_lower)
    mid = get_mid(c, mkey)
    if not wid or not mid:
        return
    exists = c.execute(
        "SELECT 1 FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?",
        (wid, mid),
    ).fetchone()
    if exists:
        return
    max_idx = c.execute(
        "SELECT COALESCE(MAX(order_index), -1) FROM word_morphemes WHERE word_id = ?",
        (wid,),
    ).fetchone()[0]
    idx = word_lower.find(surface.lower())
    s = idx if idx >= 0 else 0
    e = s + len(surface) if idx >= 0 else 0
    c.execute(
        """
        INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end)
        VALUES (?, ?, ?, ?, ?, ?)
        """,
        (wid, mid, max_idx + 1, surface, s, e),
    )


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
    mid = get_mid(c, mkey)
    vjson = json.dumps(variants, ensure_ascii=False)
    if mid is not None:
        c.execute(
            """
            UPDATE morphemes
            SET type=?, canonical_form=?, variants_json=?, meaning_zh=?, meaning_en=?, origin=?, memory_tip=?
            WHERE id=?
            """,
            (mtype, canonical, vjson, mzh, men, orig, tip, mid),
        )
        return mid
    c.execute(
        """
        INSERT INTO morphemes (morpheme_key, type, canonical_form, variants_json, meaning_zh, meaning_en, origin, memory_tip, word_count)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)
        """,
        (mkey, mtype, canonical, vjson, mzh, men, orig, tip),
    )
    return int(c.lastrowid)


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    c = conn.cursor()

    # =========================================================================
    # 1. WRONG_DECOMP SQLite & Morpheme fixes
    # =========================================================================
    # dirty, salty
    link(c, "dirty", "suffix:-y", "y")
    link(c, "salty", "root:sal", "sal")
    link(c, "salty", "suffix:-y", "y")

    # approach: rename root:propen -> root:prope
    c.execute(
        """
        UPDATE morphemes
        SET morpheme_key='root:prope', canonical_form='prope/proach', variants_json=?,
            meaning_zh='附近、接近', meaning_en='near', origin='Latin prope',
            memory_tip='approach（靠近）是 ad-（朝向）加上 prope/proach（附近），字面就是朝附近走過去。'
        WHERE morpheme_key='root:propen'
        """,
        (json.dumps(["prope", "proach"], ensure_ascii=False),),
    )
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='approach'", ("ad-(朝向) + prope/proach(附近)",))

    # behave, recover, hostage, costume -> atomic
    for w in ("behave", "recover", "hostage", "costume"):
        clear_links(c, w)
        c.execute("UPDATE words SET root_breakdown = NULL WHERE word_lower = ?", (w,))

    # climate
    unlink(c, "climate", "suffix:-ate")
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='climate'", ("clim(傾斜) + -ate(希臘語名詞詞尾)",))

    # policy: root:pol -> root:polit
    unlink(c, "policy", "root:pol")
    link(c, "policy", "root:polit", "polic")

    # terrorism, terrorist: remove suffix:-er(or)
    unlink(c, "terrorism", "suffix:-er")
    unlink(c, "terrorist", "suffix:-er")

    # controller
    c.execute(
        "UPDATE words SET root_breakdown=? WHERE word_lower='controller'",
        ("contra-(對照) + rol(卷軸→控制) + -er(人／器)",),
    )

    # extreme: remove root:trem, add prefix:ex-
    unlink(c, "extreme", "root:trem")
    link(c, "extreme", "prefix:ex-", "ex")
    c.execute(
        "UPDATE words SET root_breakdown=? WHERE word_lower='extreme'",
        ("ex-(向外，拉丁文 extremus 最高級) + trem(極端邊界) + -e(形容詞/名詞)",),
    )

    # indoor
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='indoor'", ("in(在…內) + door(門)",))

    # adjust
    unlink(c, "adjust", "root:jud")
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='adjust'", ("ad-(朝向) + juxt/just(靠近、調準)",))

    # alert: rename root:lerto -> root:ert
    c.execute(
        """
        UPDATE morphemes
        SET morpheme_key='root:ert', canonical_form='ert/erta', variants_json=?,
            meaning_zh='高處、警戒', meaning_en='watchtower, lookout', origin="Italian all'erta",
            memory_tip="alert 源自義大利文 all'erta（al- 朝向 + erta 高處/瞭望台），站在高處警戒就是「警覺的」。"
        WHERE morpheme_key='root:lerto'
        """,
        (json.dumps(["ert", "erta", "lert"], ensure_ascii=False),),
    )
    c.execute(
        "UPDATE words SET root_breakdown=? WHERE word_lower='alert'",
        ("al-(朝向，義大利文 all'erta) + erta(高處、警戒)",),
    )

    # companion
    unlink(c, "companion", "suffix:-tion")

    # counter
    c.execute(
        "UPDATE words SET root_breakdown=? WHERE word_lower='counter'",
        ("count(計算) + -er(人/器，櫃檯)；counter-(相反，反擊)",),
    )

    # tribal
    unlink(c, "tribal", "root:tribut")
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='tribal'", ("tribe(部落) + -al(屬於…的)",))

    # franchise
    unlink(c, "franchise", "suffix:-ize")

    # allege: remove root:litig, create root:leg_send
    unlink(c, "allege", "root:litig")
    ensure_morpheme(
        c,
        "root:leg_send",
        "root",
        "leg/lege",
        ["leg", "lege"],
        "派遣；委託；陳述",
        "send, appoint, state",
        "Latin lēgāre",
        "delegate（指派代表）與 allege（宣稱/陳述）皆源自拉丁文 lēgāre（派遣、委託陳述）。",
    )
    link(c, "allege", "root:leg_send", "lege")
    c.execute("UPDATE words SET root_breakdown=? WHERE word_lower='allege'", ("ad-(朝向) + leg(派遣、陳述)",))

    # predecessor
    link(c, "predecessor", "prefix:de-", "de")
    predec_wid = get_wid(c, "predecessor")
    ced_mid = get_mid(c, "root:ced")
    if predec_wid and ced_mid:
        c.execute(
            "UPDATE word_morphemes SET matched_surface='cess', span_start=5, span_end=9 WHERE word_id=? AND morpheme_id=?",
            (predec_wid, ced_mid),
        )
    c.execute(
        "UPDATE words SET root_breakdown=? WHERE word_lower='predecessor'",
        ("pre-(在…之前) + de-(離開) + ced/ceed/cess(走) + -er/-or(人)",),
    )

    # simplicity
    unlink(c, "simplicity", "suffix:-ic")
    link(c, "simplicity", "root:plic", "plic")
    c.execute(
        "UPDATE words SET root_breakdown=? WHERE word_lower='simplicity'",
        ("sim(單一) + plic(折疊) + -ity/-ty(性質)",),
    )

    # tentative
    unlink(c, "tentative", "root:tend")
    link(c, "tentative", "root:tempt", "tent")
    c.execute(
        "UPDATE words SET root_breakdown=? WHERE word_lower='tentative'",
        ("tent/tempt(嘗試、測試) + -ative(具有…傾向的)",),
    )

    # =========================================================================
    # 2. BAD_TEXT fixes (52 rows)
    # =========================================================================
    # Duplicate Australia (6113, 6142)
    aus_rows = c.execute("SELECT id FROM words WHERE word_lower='australia' ORDER BY id").fetchall()
    if len(aus_rows) > 1:
        for dup_id in [r[0] for r in aus_rows[1:]]:
            c.execute("DELETE FROM word_morphemes WHERE word_id=?", (dup_id,))
            c.execute("DELETE FROM words WHERE id=?", (dup_id,))

    # state pos=n./v.
    c.execute("UPDATE words SET pos='n./v.' WHERE word_lower='state'")

    # typos in zh_meaning
    c.execute("UPDATE words SET zh_meaning='[n.] 少數民族成員' WHERE word_lower='ethnic' AND zh_meaning LIKE '%主體某一%'")
    c.execute("UPDATE words SET zh_meaning=REPLACE(zh_meaning, '紀唸', '紀念') WHERE zh_meaning LIKE '%紀唸%'")
    c.execute("UPDATE words SET zh_meaning=REPLACE(zh_meaning, '繞軌道執行', '繞軌道運行') WHERE word_lower='orbit'")

    # imperative: rename root:perar -> root:par
    c.execute(
        """
        UPDATE morphemes
        SET morpheme_key='root:par', canonical_form='par/per', variants_json=?,
            meaning_zh='準備；命令', meaning_en='prepare, order', origin='Latin parāre / imperāre',
            memory_tip='prepare（預先準備）與 imperative（命令的、迫切的）同源於拉丁文 parāre（準備、布置）。'
        WHERE morpheme_key='root:perar'
        """,
        (json.dumps(["par", "per"], ensure_ascii=False),),
    )

    # morality: link root:mor_custom
    link(c, "morality", "root:mor_custom", "mor")

    bad_text_bd: dict[str, str] = {
        "between": "by(在…旁/之間) + twain(二)",
        "expensive": "ex-(向外) + pend/pens(稱重、花費) + -ive/-ative(具有…傾向的)",
        "spend": "pend/pens(稱重、花費)",
        "drawer": "draw(拉、抽) + -er(…的工具/物件)",
        "hardly": "hard(困難地、勉強地) + -ly(副詞後綴，語意轉為「幾乎不」)",
        "lower": "low(低的) + -er(較…的/使…)",
        "banker": "bank(銀行，源自義大利文長凳) + -er/-or(做…的人或工具)",
        "rectangle": "rect(直的／直角) + angle(角)",
        "suicide": "sui(自己) + cid(殺)",
        "urban": "urb(城市) + -an(屬於…的／形容詞)",
        "autobiography": "auto-(自己、自動) + bio-(生命) + graph/gram(寫)",
        "autograph": "auto-(自己、親筆) + graph/gram(寫)",
        "bandage": "band(帶) + -age(物品、過程)",
        "candidate": "candid(白色、坦白) + -ate(處於…狀態的人)",
        "delicate": "delic(引人入勝、精巧) + -ate(形容詞：具有…性質的)",
        "hardship": "hard(艱苦的) + -ship(處境、狀態)",
        "injure": "in-/im-(不) + jur/jus(公正、權利，引申為不公→傷害)",
        "jealousy": "jealous(嫉妒的) + -y(名詞：狀態)",
        "monument": "mon(提醒) + -ment(事物、結果)",
        "postage": "post(郵寄) + -age(費用)",
        "realistic": "real(真實的) + -ist(主義/性質) + -ic(與…相關的)",
        "usage": "us/ut/util(使用) + -age(行為、方式)",
        "voyage": "vi/via/vey(道路) + -age(過程、航程)",
        "waken": "wake(醒) + -en(使變得…)",
        "deploy": "de-(分開、展開，dis- 音變) + plic/plex/ply/ploy(折疊)",
        "ethic": "ethic(倫理、道德)",
        "morality": "moral(道德) + -ity/-ty(性質)",
        "opt": "opt(選擇)",
        "organism": "organ(器官、組織) + -ism(系統、狀態)",
        "spicy": "spice(香料，遠源拉丁文 speciēs) + -y(充滿…的)",
        "archaeology": "archaeo(古老) + log/logy(學科、研究)",
        "arithmetic": "arithm(數字) + -etic(與…有關的／轉作名詞指學科)",
        "brotherhood": "brother(兄弟) + -hood(關係、群體)",
        "bureaucrat": "bureau(局、官署) + crat(統治者、權力)",
        "dresser": "dress(整理、梳妝) + -er/-or(家具／器具)",
        "harden": "hard(堅硬的) + -en(使變得…)",
        "imperative": "in-/im-(向內) + par(準備、命令) + -ative(形容詞)",
        "maiden": "maid(少女) + -en(古英語名詞字尾)",
        "organizer": "organ(組織、機構) + -ize(使成為) + -er/-or(執行者)",
        "salvage": "salv(拯救、安全) + -age(行為、過程)",
        "savage": "silv(森林、野外) + -age(形容詞字尾，表野生的／野蠻的)",
        "sociology": "soci/socio(社會、同伴) + log/logy(學科、研究)",
        "torrent": "torr(湍急、滾沸) + -ant/-ent(呈現…狀態的)",
    }
    for w, bd in bad_text_bd.items():
        c.execute("UPDATE words SET root_breakdown = ? WHERE word_lower = ?", (bd, w))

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

    print(json.dumps({"words": total_words, "morphemes": total_morphemes, "links": total_links}, ensure_ascii=False))


if __name__ == "__main__":
    main()
