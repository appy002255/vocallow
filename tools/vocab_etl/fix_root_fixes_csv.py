#!/usr/bin/env python3
"""One-shot idempotent fix script for all 196 items in vocallow_root_fixes.csv."""

from __future__ import annotations

import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
MANIFEST_PATH = ROOT / "tools" / "vocab_etl" / "data" / "output" / "seed_manifest.json"
README_PATH = ROOT / "README.md"
WORD_DECOMP_DART = ROOT / "app" / "lib" / "utils" / "word_decomposition.dart"


def get_morpheme_id(c: sqlite3.Cursor, mkey: str) -> int | None:
    row = c.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (mkey,)).fetchone()
    return row[0] if row else None


def ensure_morpheme(
    c: sqlite3.Cursor,
    mkey: str,
    mtype: str,
    canonical: str,
    variants: list[str],
    meaning_zh: str,
    meaning_en: str,
    origin: str,
    memory_tip: str,
) -> int:
    mid = get_morpheme_id(c, mkey)
    vjson = json.dumps(variants, ensure_ascii=False)
    if mid is not None:
        c.execute(
            """
            UPDATE morphemes
            SET type=?, canonical_form=?, variants_json=?, meaning_zh=?, meaning_en=?, origin=?, memory_tip=?
            WHERE id=?
            """,
            (mtype, canonical, vjson, meaning_zh, meaning_en, origin, memory_tip, mid),
        )
        return mid
    c.execute(
        """
        INSERT INTO morphemes (morpheme_key, type, canonical_form, variants_json, meaning_zh, meaning_en, origin, memory_tip, word_count)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)
        """,
        (mkey, mtype, canonical, vjson, meaning_zh, meaning_en, origin, memory_tip),
    )
    return int(c.lastrowid)


def link_word_morpheme(
    c: sqlite3.Cursor,
    word_lower: str,
    mkey: str,
    matched_surface: str,
    order_index: int | None = None,
) -> None:
    wrow = c.execute("SELECT id, word_lower FROM words WHERE word_lower = ?", (word_lower,)).fetchone()
    mid = get_morpheme_id(c, mkey)
    if not wrow or mid is None:
        return
    wid = wrow[0]
    exists = c.execute(
        "SELECT 1 FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?",
        (wid, mid),
    ).fetchone()
    if exists:
        return
    if order_index is None:
        max_idx = c.execute(
            "SELECT COALESCE(MAX(order_index), -1) FROM word_morphemes WHERE word_id = ?",
            (wid,),
        ).fetchone()[0]
        order_index = max_idx + 1
    idx = word_lower.find(matched_surface.lower())
    s = idx if idx >= 0 else 0
    e = s + len(matched_surface) if idx >= 0 else 0
    c.execute(
        """
        INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end)
        VALUES (?, ?, ?, ?, ?, ?)
        """,
        (wid, mid, order_index, matched_surface, s, e),
    )


def merge_morpheme(c: sqlite3.Cursor, old_key: str, new_key: str) -> None:
    old_id = get_morpheme_id(c, old_key)
    new_id = get_morpheme_id(c, new_key)
    if old_id is None or new_id is None:
        return
    rows = c.execute(
        "SELECT word_id, order_index, matched_surface, span_start, span_end FROM word_morphemes WHERE morpheme_id = ?",
        (old_id,),
    ).fetchall()
    for wid, oidx, surf, s, e in rows:
        already = c.execute(
            "SELECT 1 FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?",
            (wid, new_id),
        ).fetchone()
        if not already:
            c.execute(
                """
                INSERT INTO word_morphemes (word_id, morpheme_id, order_index, matched_surface, span_start, span_end)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (wid, new_id, oidx, surf, s, e),
            )
    c.execute("DELETE FROM word_morphemes WHERE morpheme_id = ?", (old_id,))
    c.execute("DELETE FROM morphemes WHERE id = ?", (old_id,))


def delete_fake_root_and_relink(
    c: sqlite3.Cursor,
    fake_key: str,
    relinks: dict[str, list[tuple[str, str]]],
) -> None:
    fake_id = get_morpheme_id(c, fake_key)
    for word_lower, pairs in relinks.items():
        for idx, (target_key, surf) in enumerate(pairs):
            link_word_morpheme(c, word_lower, target_key, surf, order_index=idx)
    if fake_id is not None:
        c.execute("DELETE FROM word_morphemes WHERE morpheme_id = ?", (fake_id,))
        c.execute("DELETE FROM morphemes WHERE id = ?", (fake_id,))


def main() -> None:
    conn = sqlite3.connect(str(DB_PATH))
    c = conn.cursor()

    # =========================================================================
    # Phase 2: P1 DB entries & formats
    # =========================================================================
    # 1. Clean all pos with parentheticals like v./(n.) -> v.
    for wid, pos in c.execute("SELECT id, pos FROM words WHERE pos LIKE '%(%'").fetchall():
        cleaned = re.sub(r"/+\([^)]*\)", "", pos).strip()
        c.execute("UPDATE words SET pos = ? WHERE id = ?", (cleaned, wid))

    # 2. astonish: remove prefix:ex- (as) assimilation violation
    astonish_row = c.execute("SELECT id FROM words WHERE word_lower = 'astonish'").fetchone()
    ex_id = get_morpheme_id(c, "prefix:ex-")
    if astonish_row and ex_id:
        c.execute(
            "DELETE FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?",
            (astonish_row[0], ex_id),
        )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'astonish'",
        ("tonare(雷擊，源自古法文 estoner)",),
    )

    # 3. afraid: mark indivisible
    afraid_row = c.execute("SELECT id FROM words WHERE word_lower = 'afraid'").fetchone()
    if afraid_row:
        c.execute("DELETE FROM word_morphemes WHERE word_id = ?", (afraid_row[0],))
        c.execute("UPDATE words SET root_breakdown = NULL WHERE id = ?", (afraid_row[0],))

    # 4. coconut, prosperity, prosperous, forever, indoors
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'coconut'",
        ("coco(葡文：鬼臉/猴臉) + nut(堅果)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'prosperity'",
        ("pro-(向前) + sper(希望) + -ity(性質)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'prosperous'",
        ("pro-(向前) + sper(希望) + -ous(充滿…的)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'forever'",
        ("for(持續) + ever(永遠)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'indoors'",
        ("in(在…內) + door(門) + -s(副詞)",),
    )

    # 5. root:proxim memory_tip (include approximate + explicit note for proximity)
    c.execute(
        "UPDATE morphemes SET memory_tip = ? WHERE morpheme_key = 'root:proxim'",
        ("近似的 approximate 與補充字 proximity（接近，非表內補充）都帶有 proxim 核心，代表距離非常接近。",),
    )

    # =========================================================================
    # Phase 3: Create missing underlying roots & delete 31 fake roots
    # =========================================================================
    ensure_morpheme(
        c,
        "root:point",
        "root",
        "point/punct",
        ["point", "punct"],
        "點；指點",
        "point, prick",
        "Latin punctum",
        "用手指 point（指點）某個重點，puncture 則是刺穿一個點。",
    )

    fake_relinks: dict[str, dict[str, list[tuple[str, str]]]] = {
        "root:access": {"accessible": [("prefix:ad-", "ac"), ("root:ced", "cess")]},
        "root:accommodate": {"accommodation": [("prefix:ad-", "ac"), ("root:commod", "commod")]},
        "root:appoint": {"disappoint": [("prefix:dis-", "dis"), ("prefix:ad-", "ap"), ("root:point", "point")]},
        "root:belief": {"disbelief": [("prefix:dis-", "dis"), ("prefix:be-", "be"), ("root:lief", "lief")]},
        "root:casual": {"casualty": [("root:cid_fall", "cas")]},
        "root:contend": {"contention": [("prefix:con-", "con"), ("root:tend", "tent")]},
        "root:contest": {"contestant": [("prefix:con-", "con"), ("root:test", "test")]},
        "root:correspond": {"correspondence": [("prefix:con-", "cor"), ("prefix:re-", "re"), ("root:spond", "spond")]},
        "root:critic": {
            "critical": [("root:crit", "crit")],
            "criticism": [("root:crit", "crit")],
            "criticize": [("root:crit", "crit")],
        },
        "root:depart": {"departure": [("prefix:de-", "de"), ("root:part", "part")]},
        "root:detect": {"detective": [("prefix:de-", "de"), ("root:tect", "tect")]},
        "root:difficult": {"difficulty": [("prefix:dis-", "dif"), ("root:fac", "fic")]},
        "root:esteem": {"estimate": [("root:aestim", "estim")]},
        "root:estimate": {"underestimate": [("root:aestim", "estim")]},
        "root:exaggerate": {"exaggeration": [("prefix:ex-", "ex"), ("root:agger", "agger")]},
        "root:execute": {
            "execution": [("prefix:ex-", "ex"), ("root:sequ", "ecut")],
            "executive": [("prefix:ex-", "ex"), ("root:sequ", "ecut")],
        },
        "root:exist": {"existence": [("prefix:ex-", "ex"), ("root:stat", "ist")]},
        "root:import": {
            "importance": [("prefix:in_into-", "im"), ("root:port", "port")],
            "important": [("prefix:in_into-", "im"), ("root:port", "port")],
        },
        "root:industry": {
            "industrial": [("prefix:in_into-", "in"), ("root:struct", "str")],
            "industrialize": [("prefix:in_into-", "in"), ("root:struct", "str")],
        },
        "root:inform": {
            "information": [("prefix:in_into-", "in"), ("root:form", "form")],
            "informative": [("prefix:in_into-", "in"), ("root:form", "form")],
        },
        "root:intellect": {"intellectual": [("prefix:inter-", "intel"), ("root:leg", "lect")]},
        "root:investigate": {
            "investigation": [("prefix:in_into-", "in"), ("root:vestig", "vestig")],
            "investigator": [("prefix:in_into-", "in"), ("root:vestig", "vestig")],
        },
        "root:logic": {"logical": [("root:log", "log")]},
        "root:occasion": {"occasional": [("prefix:ob-", "oc"), ("root:cid_fall", "cas")]},
        "root:occur": {"occurrence": [("prefix:ob-", "oc"), ("root:cur", "cur")]},
        "root:observe": {
            "observation": [("prefix:ob-", "ob"), ("root:serv", "serv")],
            "observer": [("prefix:ob-", "ob"), ("root:serv", "serv")],
        },
        "root:orient": {"orientation": [("root:ori", "ori")]},
        "root:rebel": {"rebellion": [("prefix:re-", "re"), ("root:bel", "bel")]},
        "root:republic": {"republican": [("root:res_thing", "re"), ("root:publ", "publ")]},
        "root:respect": {
            "respectable": [("prefix:re-", "re"), ("root:spect", "spect")],
            "respectful": [("prefix:re-", "re"), ("root:spect", "spect")],
        },
        "root:tenant": {"lieutenant": [("root:tain", "ten")]},
        "root:translate": {
            "translation": [("prefix:trans-", "trans"), ("root:lat", "lat")],
            "translator": [("prefix:trans-", "trans"), ("root:lat", "lat")],
        },
    }
    for fkey, relinks in fake_relinks.items():
        delete_fake_root_and_relink(c, fkey, relinks)

    # Merge 10 split roots
    merge_morpheme(c, "root:exampl", "root:empt")
    c.execute("UPDATE words SET root_breakdown = ? WHERE word_lower = 'sample'", ("ex-(出) + empt(拿取)",))

    merge_morpheme(c, "root:reg", "root:rect")
    merge_morpheme(c, "root:public", "root:publ")
    merge_morpheme(c, "root:plaud", "root:plod")
    merge_morpheme(c, "root:popul", "root:pop")
    merge_morpheme(c, "root:origin", "root:ori")
    c.execute(
        "UPDATE morphemes SET canonical_form = ?, variants_json = ? WHERE morpheme_key = 'root:ori'",
        ("ori/origin", json.dumps(["ori", "origin", "orient"], ensure_ascii=False)),
    )
    merge_morpheme(c, "root:pir", "root:per_cmd")
    merge_morpheme(c, "root:pos_power", "root:pot")
    merge_morpheme(c, "root:cuss", "root:quat")
    merge_morpheme(c, "root:lax", "root:leas")

    # Split root:ple and delete
    delete_fake_root_and_relink(
        c,
        "root:ple",
        {
            "compliment": [("prefix:con-", "com"), ("root:plen", "pli")],
            "display": [("prefix:dis-", "dis"), ("root:plic", "play")],
        },
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'compliment'",
        ("con-/com-(完全) + plen/pli(滿) + -ment(名詞)",),
    )

    # Remove colliding variants from root:lev & root:mens
    c.execute(
        "UPDATE morphemes SET canonical_form = ?, variants_json = ? WHERE morpheme_key = 'root:lev'",
        ("lev/liev", json.dumps(["lev", "liev", "lief"], ensure_ascii=False)),
    )
    c.execute(
        "UPDATE morphemes SET canonical_form = ?, variants_json = ? WHERE morpheme_key = 'root:mens'",
        ("mens/meas/met", json.dumps(["mens", "meas", "met"], ensure_ascii=False)),
    )

    # root:tornare -> merge/upgrade into root:turn (turn/tour/torn)
    ensure_morpheme(
        c,
        "root:turn",
        "root",
        "turn/tour/torn",
        ["turn", "tour", "torn", "torney"],
        "轉動；周遊",
        "turn, turn around",
        "Latin tornare",
        "turn（轉向）、return（轉回）與 tour（繞行旅遊）都源自拉丁文 tornare（在車床上旋轉）。",
    )
    merge_morpheme(c, "root:tornare", "root:turn")
    for w, surf in [("turn", "turn"), ("return", "turn"), ("tour", "tour"), ("tourist", "tour")]:
        link_word_morpheme(c, w, "root:turn", surf)

    # =========================================================================
    # Phase 4: Missing self-links (18) + Promoted Tier 4 dead chips (16)
    # =========================================================================
    self_links = [
        ("ethic", "root:ethic", "ethic"),
        ("text", "root:text", "text"),
        ("textbook", "root:text", "text"),
        ("act", "root:act", "act"),
        ("form", "root:form", "form"),
        ("part", "root:part", "part"),
        ("press", "root:press", "press"),
        ("sign", "root:sign", "sign"),
        ("real", "root:real", "real"),
        ("civil", "root:civil", "civil"),
        ("class", "root:class", "class"),
        ("cover", "root:cover", "cover"),
        ("claim", "root:claim", "claim"),
        ("mark", "root:mark", "mark"),
        ("opt", "root:opt", "opt"),
        ("firm", "root:firm", "firm"),
        ("work", "root:work", "work"),
        ("hand", "root:hand", "hand"),
    ]
    for w, mk, surf in self_links:
        link_word_morpheme(c, w, mk, surf)

    # 16 Promoted Tier 4 morphemes
    promoted = [
        ("root:nucle", "root", "nucle", ["nucle"], "核心；果仁", "kernel, core", "Latin nucleus", "nucleus（細胞核/核心）與 nuclear（核能的）都代表最中心的核。", [("nuclear", "nucle"), ("nucleus", "nucle")]),
        ("root:lys", "root", "lys/lyz", ["lys", "lyz"], "解開；分解", "loosen, dissolve", "Greek lysis", "analysis（分析）與 analyze（解析）都是把複雜問題一層層解開。", [("analysis", "lys"), ("analyze", "lyz"), ("analyst", "lys")]),
        ("root:facil", "root", "facil", ["facil"], "容易的", "easy", "Latin facilis", "facilitate（促進/使容易）與 facility（設施/便利）都源自「容易做」。", [("facility", "facil"), ("facilitate", "facil")]),
        ("root:discip", "root", "discip", ["discip"], "學習；教導", "learn, pupil", "Latin discipulus", "disciple（門徒）跟著師父學習，discipline（紀律/學科）則是訓練規範。", [("discipline", "discip"), ("disciple", "discip")]),
        ("root:trem", "root", "trem", ["trem"], "發抖；極端", "tremble, utmost", "Latin tremere / extremus", "tremendous（驚人的）字面是「令人發抖的」；extreme 則指最遠端。", [("extreme", "trem"), ("tremendous", "trem")]),
        ("prefix:di-", "prefix", "di-", ["di"], "雙；分開", "two, apart", "Greek di- / Latin dis-", "diploma 原指「對摺的兩頁文書」，diverse 與 divorce 則表達「分開轉向」。", [("diploma", "di"), ("diverse", "di"), ("divorce", "di"), ("dilemma", "di")]),
        ("prefix:ana-", "prefix", "ana-", ["ana"], "向上；分開", "up, apart, throughout", "Greek ana-", "analysis（分析）與 analyze（解析）用 ana- 表達「由上到下徹底拆開」。", [("analysis", "ana"), ("analyze", "ana"), ("analyst", "ana")]),
        ("suffix:-itude", "suffix", "-itude", ["itude"], "名詞：狀態、性質", "noun: state or quality", "Latin -itudo", "attitude（態度）、gratitude（感激）、altitude（高度）都用 -itude 構成抽象名詞。", [("attitude", "itude"), ("gratitude", "itude"), ("altitude", "itude"), ("latitude", "itude"), ("longitude", "itude"), ("solitude", "itude")]),
        ("suffix:-ile", "suffix", "-ile", ["ile"], "形容詞/名詞：易…的、物體", "capable of, pertaining to", "Latin -ilis", "fertile（肥沃的）、fragile（易碎的）、missile（可投射物/飛彈）皆屬此字尾。", [("missile", "ile"), ("fertile", "ile"), ("fragile", "ile"), ("hostile", "ile"), ("juvenile", "ile"), ("textile", "ile")]),
        ("suffix:-ics", "suffix", "-ics", ["ics"], "名詞：學科、領域", "noun: field of study", "Greek -ika", "politics（政治學）、economics（經濟學）、physics（物理學）都用 -ics 表示學門。", [("politics", "ics"), ("economics", "ics"), ("electronics", "ics"), ("physics", "ics"), ("athletics", "ics"), ("genetics", "ics")]),
        ("suffix:-acy", "suffix", "-acy", ["acy"], "名詞：性質、狀態、職位", "noun: quality or state", "Latin -acia", "accuracy（準確度）、privacy（隱私）、diplomacy（外交）都用 -acy 構成抽象名詞。", [("accuracy", "acy"), ("privacy", "acy"), ("conspiracy", "acy"), ("diplomacy", "acy"), ("intimacy", "acy")]),
        ("suffix:-some", "suffix", "-some", ["some"], "形容詞：充滿…的、令人…的", "adj: full of, tending to", "Old English -sum", "awesome（令人敬畏的）與 troublesome（令人煩惱的）都用 -some 表示「帶來某種感受」。", [("troublesome", "some"), ("awesome", "some"), ("lonesome", "some"), ("tiresome", "some"), ("wholesome", "some")]),
        ("suffix:-ine", "suffix", "-ine", ["ine"], "名詞/形容詞：…的、物質", "adj/noun: pertaining to", "Latin -inus", "masculine（男性的）、feminine（女性的）與 vaccine（疫苗）都帶有 -ine 字尾。", [("discipline", "ine"), ("masculine", "ine"), ("feminine", "ine"), ("vaccine", "ine")]),
        ("suffix:-etic", "suffix", "-etic", ["etic"], "形容詞：與…有關的", "adj: pertaining to", "Greek -etikos", "theoretical（理論的）、pathetic（可憐的）、cosmetic（化妝用的）皆使用 -etic。", [("pathetic", "etic"), ("theoretical", "etic"), ("arithmetic", "etic"), ("cosmetic", "etic")]),
        ("suffix:-ar", "suffix", "-ar", ["ar"], "形容詞：屬於…的", "adj: pertaining to", "Latin -aris", "nuclear（核的）、polar（極地的）、spectacular（壯觀的）在字根含 l 時常改用 -ar 取代 -al。", [("nuclear", "ar"), ("spectacular", "ar"), ("polar", "ar")]),
        ("suffix:-ry", "suffix", "-ry", ["ry"], "名詞：集合、性質、場所", "noun: state, collection, place", "Old French -erie", "poetry（詩集）、bravery（勇敢）、scenery（風景總稱）都用 -ry 構成名詞。", [("poetry", "ry"), ("bravery", "ry"), ("scenery", "ry")]),
    ]
    for mk, mt, can, var, mzh, men, orig, tip, links in promoted:
        ensure_morpheme(c, mk, mt, can, var, mzh, men, orig, tip)
        for w, surf in links:
            link_word_morpheme(c, w, mk, surf)

    # =========================================================================
    # Phase 5: Fix all Tier 4 root_breakdown missing Chinese & parens
    # =========================================================================
    breakdown_fixes: dict[str, str] = {
        "during": "dur(持續) + -ing(介係詞/分詞)",
        "minute": "minu(微小) + -te(名詞/形容詞)",
        "police": "pol(城市/城邦，同 politics/policy) + -ice(名詞)",
        "individual": "in-(不) + divide(分開) + -ual(形容詞/名詞)",
        "personality": "person(人) + -al(形容詞) + -ity(性質)",
        "technology": "tech(技藝) + -no-(連接) + logy(學科)",
        "captain": "capt(頭/首領) + -ain(名詞：人)",
        "communicate": "com-(共同) + mun(分享、服務) + -ic-(連接) + -ate(動詞)",
        "extreme": "ex-(向外) + trem(最遠邊界) + -e(名詞/形容詞)",
        "journey": "journ(日) + -ey(名詞：行程)",
        "minus": "minu(減少) + -s(介係詞/名詞)",
        "scientific": "sci(知道) + -ent(形容詞) + -ific(產生…的)",
        "scissors": "scis/cis(切，同 decide/precise) + -or(器具) + -s(複數)",
        "vocabulary": "voc(聲音/詞) + -abul(名詞) + -ary(集合)",
        "analyze": "ana-(分開) + lyz/lys(解開) + -e(動詞)",
        "apology": "apo-(離開) + log(說話/道理) + -y(名詞)",
        "catalogue": "cata-(向下) + log(列出/說話) + -ue(名詞)",
        "communication": "com-(共同) + mun(分享、服務) + -ic-(連接) + -ation(名詞)",
        "congratulate": "con-(共同) + grat(感謝/喜悅) + -ulate(動詞)",
        "conventional": "con-(共同) + vent(來) + -ion(名詞) + -al(屬於…的)",
        "costume": "co-(共同) + stum(習慣/穿戴) + -e(名詞)",
        "definite": "de-(完全) + fin(界線) + -ite(形容詞)",
        "diploma": "di-(雙) + plom(摺疊) + -a(名詞)",
        "distinguished": "di-(分開) + stingu(刺/區分) + -ish(動詞) + -ed(形容詞)",
        "diverse": "di-(分開) + vers(轉向) + -e(形容詞)",
        "divorce": "di-(分開) + vorc(轉向) + -e(動詞/名詞)",
        "elegant": "e-(出) + leg(挑選) + -ant(形容詞)",
        "enthusiasm": "en-(在內) + thus(神) + -asm(名詞：狀態)",
        "fertile": "fert(攜帶/結果實) + -ile(易…的)",
        "horizon": "horiz(劃定界線) + -on(名詞)",
        "maximum": "max(最大) + -imum(最高級名詞)",
        "minimum": "minim(小) + -um(名詞)",
        "minister": "min(小/僕從) + -ister(名詞：人)",
        "moderate": "moder(尺度/適度) + -ate(形容詞/動詞)",
        "monitor": "mon(提醒/警告) + -itor(名詞：人/器)",
        "penalty": "pen(懲罰) + -alty(名詞)",
        "permanent": "per-(貫穿始終) + man(停留) + -ent(形容詞)",
        "pregnant": "pre-(在…之前) + gn(出生) + -ant(形容詞)",
        "pronunciation": "pro-(向外) + nunci(宣告/發音) + -ation(名詞)",
        "protein": "prote(第一/首要) + -in(名詞：物質)",
        "species": "spec(看/外觀種類) + -ies(名詞)",
        "statistic": "stat(站立/國家狀態) + -ist(名詞) + -ic(形容詞/名詞)",
        "stocking": "stock(長筒襪/存貨) + -ing(名詞)",
        "tremendous": "trem(發抖/驚人) + -end(形容詞) + -ous(充滿…的)",
        "vegetarian": "veget(植物、生長) + -ar(屬於…的) + -ian(…的人)",
        "activist": "act(行動) + -ive(形容詞) + -ist(從事者)",
        "administrator": "ad-(朝向) + ministr(服務、管理) + -ate(動詞) + -or(人)",
        "antique": "antiq(古老/在先) + -ue(形容詞/名詞)",
        "commentator": "comment(評論) + -at(連接) + -or(人)",
        "constraint": "con-(一起) + strain(拉緊) + -t(名詞)",
        "criterion": "crit(判斷/篩選) + -erion(名詞：標準)",
        "facilitate": "facil(容易) + -it(連接) + -ate(使…)",
        "faculty": "fac(做/能力) + -ul(連接) + -ty(名詞)",
        "format": "form(形狀) + -at(名詞)",
        "genetics": "gen(出生/基因) + -et(連接) + -ics(學科)",
        "habitat": "hab(居住) + -it(反覆) + -at(名詞：場所)",
        "hostile": "host(敵人/外人) + -ile(…的)",
        "hypothesis": "hypo-(在下方) + thes(放置/論點) + -is(名詞)",
        "medication": "med(治療) + -ic(形容詞) + -ation(名詞)",
        "miniature": "mini(小) + -ature(名詞)",
        "pedestrian": "ped(腳) + -estr(行進) + -ian(人)",
        "practitioner": "pract(實踐) + -it(連接) + -ion(名詞) + -er(人)",
        "predator": "pred(獵物、掠奪) + -ate(動詞) + -or(人/動物)",
        "premier": "prem/prim(第一) + -ier(名詞/形容詞)",
        "premium": "pre-(在前) + em(拿取) + -ium(名詞)",
        "presumably": "pre-(在…之前) + sum/sumpt(拿取、認定) + -able(可…的) + -ly(副詞)",
        "ridiculous": "ridic(笑) + -ul(連接) + -ous(…的)",
        "scenario": "scen(舞台/場景，同 scene) + -ario(名詞)",
        "senator": "sen(年長/元老) + -at(連接) + -or(人)",
        "sophisticated": "soph(智慧) + -ist(人) + -ic(形容詞) + -ate(動詞) + -ed(形容詞)",
        "spectacular": "spect(看) + -acul(連接) + -ar(…的)",
        "spectator": "spect(看) + -at(連接) + -or(人)",
        "stimulus": "stimul(刺/激勵) + -us(名詞)",
        "supposedly": "suppose(假定) + -ed(過去分詞) + -ly(副詞)",
        "supreme": "suprem(最高) + -e(形容詞)",
        "theoretical": "theor(理論) + -etic(與…有關的) + -al(…的)",
        "undoubtedly": "un-(不) + doubt(懷疑) + -ed(形容詞) + -ly(副詞)",
        "unprecedented": "un-(無) + preced(先例) + -ent(名詞/形容詞) + -ed(形容詞)",
        "accordingly": "ac-(朝向、一致) + cord(心) + -ing(分詞) + -ly(副詞)",
        "archive": "arch(起點/政府檔案) + -ive(名詞)",
        "auditorium": "aud(聽) + -it(連接) + -orium(場所)",
        "conscientious": "con-(完全) + sci(知道) + -ent(名詞/形容詞) + -ious(充滿…的)",
        "conspiracy": "con-(共同) + spir(呼吸/密謀) + -acy(名詞：狀態)",
        "cosmetic": "cosm(宇宙/秩序/裝飾) + -etic(與…有關的)",
        "definitive": "de-(完全、劃出) + fin(界線) + -it(連接) + -ive(形容詞)",
        "disciple": "discip(學習) + -le(名詞：人)",
        "heterosexual": "hetero-(異) + sex(性別) + -ual(形容詞)",
        "hierarchy": "hier(神聖/階級) + arch(統治) + -y(名詞)",
        "homosexual": "homo-(同) + sex(性別) + -ual(形容詞)",
        "hypocrite": "hypo-(在下) + crit(判斷) + -e(名詞：人)",
        "meditate": "med(思量/治療) + -it(連接) + -ate(動詞)",
        "mentality": "ment(心智) + -al(形容詞) + -ity(名詞)",
        "miscellaneous": "misc(混合) + -ell(連接) + -aneous(…的)",
        "navigate": "nav(船) + ig(駕駛) + -ate(動詞)",
        "nucleus": "nucle(核心) + -us(名詞)",
        "patriot": "patri(父親/祖國) + -ot(名詞：人)",
        "pending": "pend(懸掛/未決) + -ing(形容詞/介係詞)",
        "persevere": "per-(徹底) + sever(嚴格/堅持) + -e(動詞)",
        "renowned": "re-(再) + nown(名字/名聲) + -ed(形容詞)",
        "simplicity": "simpl(單一、簡單) + -ic(形容詞) + -ity(名詞)",
        "telecommunications": "tele-(遠距離) + commun(共同) + -ic(連接) + -ation(行為) + -s(複數)",
        "terrace": "terr(土地) + -ace(名詞)",
        "textile": "text(編織) + -ile(物體/可…的)",
        "utensil": "ut(使用) + -ensil(名詞：器具)",
        "vaccine": "vacc(牛) + -ine(名詞：物質)",
        "vitality": "vit/viv(生命) + -al(形容詞) + -ity(名詞)",
    }
    for w, bd in breakdown_fixes.items():
        c.execute("UPDATE words SET root_breakdown = ? WHERE word_lower = ?", (bd, w))

    # =========================================================================
    # Phase 5b: vocallow_part_fixes.csv (root:part family + suffix:-icle + apartment)
    # =========================================================================
    c.execute(
        "UPDATE morphemes SET canonical_form = ?, variants_json = ? WHERE morpheme_key = 'root:part'",
        ("part/parc", json.dumps(["part", "parc"], ensure_ascii=False)),
    )
    ensure_morpheme(
        c,
        "suffix:-icle",
        "suffix",
        "-icle",
        ["icle", "icul"],
        "名詞：微小、小物件",
        "noun: small, diminutive",
        "Latin -iculus / -icula",
        "particle（小微粒）是 part（部分）加上 -icle（微小）；vehicle 則是「載運的小工具」。",
    )
    part_links = [
        ("particular", [("root:part", "part"), ("suffix:-ar", "ar")]),
        ("particle", [("root:part", "part"), ("suffix:-icle", "icle")]),
        ("counterpart", [("prefix:counter-", "counter"), ("root:part", "part")]),
        ("partner", [("root:part", "part")]),
        ("party", [("root:part", "part")]),
        ("parcel", [("root:part", "parc")]),
        ("vehicle", [("suffix:-icle", "icle")]),
    ]
    for w, pairs in part_links:
        for mk, surf in pairs:
            link_word_morpheme(c, w, mk, surf)

    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'particular'",
        ("part(部分) + -icul(小詞) + -ar(…的)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'particle'",
        ("part(部分) + -icle(微小)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'counterpart'",
        ("counter-(相對應) + part(部分)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'partner'",
        ("part(份額/夥伴，源自古法文 parçonier)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'party'",
        ("part(部分，分出來的一群人) + -y(名詞)",),
    )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'parcel'",
        ("parc(部分，源自法文 parcelle 小份) + -el(小)",),
    )
    apt_row = c.execute("SELECT id FROM words WHERE word_lower = 'apartment'").fetchone()
    ad_id = get_morpheme_id(c, "prefix:ad-")
    if apt_row and ad_id:
        c.execute(
            "DELETE FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?",
            (apt_row[0], ad_id),
        )
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'apartment'",
        ("a-(隔開/一旁，義大利文 a parte) + part(部分) + -ment(名詞)",),
    )

    # =========================================================================
    # Phase 5c: monster & monitor -> root:mon
    # =========================================================================
    link_word_morpheme(c, "monster", "root:mon", "mon")
    link_word_morpheme(c, "monitor", "root:mon", "mon")
    c.execute(
        "UPDATE words SET root_breakdown = ? WHERE word_lower = 'monster'",
        ("mon(警告/預兆，源自拉丁文 monere) + -ster(名詞)",),
    )

    # =========================================================================
    # Recompute word_count & bump seed version metadata
    # =========================================================================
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

    # Update DB schema/seed metadata if meta table exists
    tables = {r[0] for r in c.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()}
    if "meta" in tables:
        c.execute("INSERT OR REPLACE INTO meta (key, value) VALUES ('morpheme_count', ?)", (str(total_morphemes),))

    conn.commit()
    conn.close()

    # Update seed_manifest.json
    if MANIFEST_PATH.exists():
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
        if isinstance(manifest.get("stats"), dict):
            manifest["stats"]["morphemes"] = total_morphemes
        manifest["total_words"] = total_words
        manifest["total_morphemes"] = total_morphemes
        manifest["total_word_morphemes"] = total_links
        MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # Update word_decomposition.dart comment count
    if WORD_DECOMP_DART.exists():
        txt = WORD_DECOMP_DART.read_text(encoding="utf-8")
        txt_new = re.sub(r"\b\d+-morpheme catalog\b", f"{total_morphemes}-morpheme catalog", txt)
        if txt_new != txt:
            WORD_DECOMP_DART.write_text(txt_new, encoding="utf-8")

    # Update README.md morpheme count if present
    if README_PATH.exists():
        rtxt = README_PATH.read_text(encoding="utf-8")
        rtxt_new = re.sub(r"197 組", f"{total_morphemes} 組", rtxt)
        if rtxt_new != rtxt:
            README_PATH.write_text(rtxt_new, encoding="utf-8")

    print(json.dumps({"words": total_words, "morphemes": total_morphemes, "links": total_links}, ensure_ascii=False))


if __name__ == "__main__":
    main()
