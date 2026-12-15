"""Apply curated review decisions (vocallow_review_decisions.csv) + 154 appendix examples to SQLite.

Idempotent script that:
1. Splits the 4 mixed morphemes (root:port, root:serv, root:temp, prefix:in-)
   and rewires all linked word_morphemes rows cleanly.
2. Clears indivisible ('不拆') words from word_morphemes and root_breakdown.
3. Updates cognate families & French origin reminders on morphemes.
4. Applies curated word_morphemes + root_breakdown fixes with verified
   non-overlapping span_start/span_end bounds.
5. Populates English & Traditional Chinese example sentences for all 154 appendix words.
6. Recalculates morphemes.word_count, prunes zero-count orphans, and validates DB integrity.
"""

from __future__ import annotations

import json
import sqlite3
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from appendix_examples_data import get_appendix_example

REPO_ROOT = Path(__file__).resolve().parents[2]
DB_PATH = REPO_ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"


def ensure_morpheme(
    cur: sqlite3.Cursor,
    morpheme_key: str,
    mtype: str,
    canonical_form: str,
    variants: list[str],
    meaning_zh: str,
    origin: str | None = None,
    memory_tip: str | None = None,
) -> int:
    row = cur.execute(
        "SELECT id FROM morphemes WHERE morpheme_key = ?", (morpheme_key,)
    ).fetchone()
    if row:
        cur.execute(
            """
            UPDATE morphemes
            SET canonical_form = ?,
                variants_json = ?,
                meaning_zh = ?,
                origin = COALESCE(?, origin),
                memory_tip = COALESCE(?, memory_tip)
            WHERE id = ?
            """,
            (
                canonical_form,
                json.dumps(variants, ensure_ascii=False),
                meaning_zh,
                origin,
                memory_tip,
                row[0],
            ),
        )
        return int(row[0])
    cur.execute(
        """
        INSERT INTO morphemes (
            morpheme_key, type, canonical_form, variants_json,
            meaning_zh, meaning_en, origin, memory_tip, word_count
        ) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, 0)
        """,
        (
            morpheme_key,
            mtype,
            canonical_form,
            json.dumps(variants, ensure_ascii=False),
            meaning_zh,
            origin,
            memory_tip,
        ),
    )
    return int(cur.lastrowid)


def get_morpheme_id(cur: sqlite3.Cursor, morpheme_key: str) -> int:
    row = cur.execute(
        "SELECT id FROM morphemes WHERE morpheme_key = ?", (morpheme_key,)
    ).fetchone()
    if not row:
        raise KeyError(f"Missing morpheme_key in DB: {morpheme_key}")
    return int(row[0])


def compute_spans(word_lower: str, pieces: list[tuple[str, str]]) -> list[tuple[str, str, int, int]]:
    """Computes strictly increasing, in-bounds, non-overlapping spans for each (morpheme_key, surface)."""
    result: list[tuple[str, str, int, int]] = []
    cursor = 0
    n = len(word_lower)
    for mkey, surf in pieces:
        s = surf.lower().replace("-", "").strip()
        if not s:
            continue
        idx = word_lower.find(s, cursor)
        if idx == -1:
            # Fallback: try finding anywhere >= cursor using shortest prefix/stem match
            found = -1
            for trim in range(1, min(3, len(s))):
                sub = s[:-trim]
                if len(sub) >= 2:
                    pos = word_lower.find(sub, cursor)
                    if pos != -1:
                        found = pos
                        s = sub
                        break
            if found == -1:
                # Try from 0 only if non-overlapping with previous end
                pos0 = word_lower.find(s)
                if pos0 != -1 and pos0 >= cursor:
                    idx = pos0
                else:
                    raise ValueError(
                        f"Cannot align surface '{surf}' in '{word_lower}' from cursor={cursor} (pieces={pieces})"
                    )
            else:
                idx = found
        end = idx + len(s)
        if idx < cursor or end > n:
            raise ValueError(f"Invalid span [{idx}, {end}) for '{word_lower}' surface '{surf}'")
        result.append((mkey, s, idx, end))
        cursor = end
    return result


def set_word_morphemes(
    cur: sqlite3.Cursor,
    word_lower: str,
    pieces: list[tuple[str, str]],
    root_breakdown: str,
) -> int:
    rows = cur.execute(
        "SELECT id, word_lower FROM words WHERE is_active = 1 AND word_lower = ?",
        (word_lower,),
    ).fetchall()
    if not rows:
        print(f"  [WARN] word not found in DB: {word_lower}")
        return 0
    spans = compute_spans(word_lower, pieces)
    for wid, _ in rows:
        cur.execute("DELETE FROM word_morphemes WHERE word_id = ?", (wid,))
        for order_idx, (mkey, surf, s_start, s_end) in enumerate(spans):
            mid = get_morpheme_id(cur, mkey)
            cur.execute(
                """
                INSERT INTO word_morphemes (
                    word_id, morpheme_id, order_index, matched_surface, span_start, span_end
                ) VALUES (?, ?, ?, ?, ?, ?)
                """,
                (wid, mid, order_idx, surf, s_start, s_end),
            )
        cur.execute(
            "UPDATE words SET root_breakdown = ? WHERE id = ?",
            (root_breakdown, wid),
        )
    return len(rows)


def set_word_breakdown_only(cur: sqlite3.Cursor, word_lower: str, root_breakdown: str) -> int:
    rows = cur.execute(
        "SELECT id FROM words WHERE is_active = 1 AND word_lower = ?", (word_lower,)
    ).fetchall()
    for (wid,) in rows:
        cur.execute(
            "UPDATE words SET root_breakdown = ? WHERE id = ?",
            (root_breakdown, wid),
        )
    return len(rows)


def main() -> None:
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    # =========================================================================
    # 1. Ensure new & updated morphemes (4 mixed-root splits + cognate families)
    # =========================================================================
    # 1A. Split 4 mixed roots
    ensure_morpheme(
        cur, "root:port", "root", "port", ["port"], "搬運、攜帶",
        origin="Latin", memory_tip="port(搬運)：export(運出)、import(運入)、portable(可攜帶的)、report(帶回消息)。",
    )
    port_harbor_id = ensure_morpheme(
        cur, "root:port_harbor", "root", "port", ["port"], "港口、門戶",
        origin="Latin", memory_tip="port(港口/門戶)：opportunity(迎向港口的順風→機會)、port(港口)、passport(通關護照)。",
    )
    ensure_morpheme(
        cur, "root:serv", "root", "serv", ["serv"], "保存、守護、觀察",
        origin="Latin", memory_tip="serv(保存/守護)：preserve(預先保存)、reserve(保留)、conserve(共同保育)、observe(持續觀察)、reservoir(蓄水庫)。",
    )
    serv_serve_id = ensure_morpheme(
        cur, "root:serv_serve", "root", "serv", ["serv"], "服務、僕役",
        origin="Latin", memory_tip="serv(服務/僕役)：serve(服務)、servant(僕人)、deserve(應得)、server(伺服器/服務生)、dessert(古法文「撤下餐桌服務」→甜點)。",
    )
    ensure_morpheme(
        cur, "root:temp", "root", "temp/tempor", ["temp", "tempor"], "時間",
        origin="Latin", memory_tip="temp/tempor(時間)：temporary(暫時的)、contemporary(當代的)、tempo(節奏/速度)。",
    )
    temp_temper_id = ensure_morpheme(
        cur, "root:temp_temper", "root", "temper/temp", ["temper", "temp"], "適度、混合、節制",
        origin="Latin", memory_tip="temper(適度/調和)：temper(脾氣/調和)、temperature(溫度)、temperate(溫和節制的)。",
    )
    ensure_morpheme(
        cur, "prefix:in-", "prefix", "in-/im-/il-/ir-", ["in-", "im-", "il-", "ir-"], "不、無（否定）",
        origin="Latin", memory_tip="否定字首 in-/im-/il-/ir-：independent(獨立/不依賴)、individual(不可分割→個人)、infinite(無限)、invariably(不變地)。",
    )
    in_into_id = ensure_morpheme(
        cur, "prefix:in_into-", "prefix", "in-/im-/il-/ir-", ["in-", "im-", "il-", "ir-"], "向內、進入、使成為",
        origin="Latin", memory_tip="方向字首 in-/im-：include(包入)、import(運入)、inhabit(住入)、incorporate(納入)、indoor(室內)、incentive(激勵)。",
    )

    # Rewire existing words for the 4 split roots
    old_port_id = get_morpheme_id(cur, "root:port")
    for w in ("opportunity",):
        cur.execute(
            """
            UPDATE word_morphemes SET morpheme_id = ?
            WHERE morpheme_id = ? AND word_id IN (SELECT id FROM words WHERE word_lower = ?)
            """,
            (port_harbor_id, old_port_id, w),
        )

    old_serv_id = get_morpheme_id(cur, "root:serv")
    for w in ("servant", "serve", "deserve", "server", "sergeant", "dessert"):
        cur.execute(
            """
            UPDATE word_morphemes SET morpheme_id = ?
            WHERE morpheme_id = ? AND word_id IN (SELECT id FROM words WHERE word_lower = ?)
            """,
            (serv_serve_id, old_serv_id, w),
        )

    old_temp_id = get_morpheme_id(cur, "root:temp")
    for w in ("temper", "temperature", "temperate"):
        cur.execute(
            """
            UPDATE word_morphemes SET morpheme_id = ?
            WHERE morpheme_id = ? AND word_id IN (SELECT id FROM words WHERE word_lower = ?)
            """,
            (temp_temper_id, old_temp_id, w),
        )

    # Rewire prefix:in- (111 words) -> directional ones go to prefix:in_into-
    negative_in_words = {
        "enemy", "ignore", "independence", "independent", "individual",
        "immediate", "innocent", "incredible", "infant", "innocence",
        "injure", "immense", "immune", "indifferent", "inevitable",
        "infinite", "insane", "intact", "indignant", "injustice",
        "innumerable", "invaluable", "invariably",
    }
    old_in_id = get_morpheme_id(cur, "prefix:in-")
    in_rows = cur.execute(
        """
        SELECT wm.word_id, w.word_lower
        FROM word_morphemes wm JOIN words w ON w.id = wm.word_id
        WHERE wm.morpheme_id = ?
        """,
        (old_in_id,),
    ).fetchall()
    for wid, wl in in_rows:
        if wl not in negative_in_words:
            cur.execute(
                "UPDATE word_morphemes SET morpheme_id = ? WHERE word_id = ? AND morpheme_id = ?",
                (in_into_id, wid, old_in_id),
            )

    # =========================================================================
    # 1B. Split root:leg (choose/read) vs root:leg_law (law)
    #     and prefix:a- (Old English state/up) vs prefix:a_neg- (Greek not/without)
    # =========================================================================
    ensure_morpheme(
        cur, "root:leg", "root", "leg/lect", ["leg", "lect", "lig"], "挑選、收集、閱讀",
        origin="Latin", memory_tip="雙眼挑選並把字句收集起來的動作，象徵閱讀、挑選與彙整。",
    )
    leg_law_id = ensure_morpheme(
        cur, "root:leg_law", "root", "leg/lex/legis", ["leg", "lex", "legis"], "法律、法條",
        origin="Latin", memory_tip="古羅馬成文法條的意象，象徵法律規範與立法權。",
    )
    ensure_morpheme(
        cur, "prefix:a-", "prefix", "a-", ["a-"], "在…狀態、向上（古英語）",
        origin="Old English", memory_tip="古英語加在詞首表示「處於某種狀態或朝某方向」，如向上起身或留在原地。",
    )
    a_neg_id = ensure_morpheme(
        cur, "prefix:a_neg-", "prefix", "a-/an-", ["a-", "an-"], "無、不（希臘否定前綴）",
        origin="Greek", memory_tip="希臘文表示「沒有、缺少」的否定概念（母音前作 an-）。",
    )

    # Ensure additional prefixes / suffixes / cognate-family roots with single-sentence imagery tips
    ensure_morpheme(cur, "prefix:cata-", "prefix", "cata-", ["cata-"], "向下、完全", origin="Greek", memory_tip="由高處向下落到底部的意象，象徵向下或徹頭徹尾。")
    ensure_morpheme(cur, "prefix:epi-", "prefix", "epi-", ["epi-"], "在…之上、在…之間", origin="Greek", memory_tip="覆蓋在表面或散布在群體之間的意象。")
    ensure_morpheme(cur, "prefix:infra-", "prefix", "infra-", ["infra-"], "在…之下、基礎", origin="Latin", memory_tip="墊在結構最底層的意象，象徵底層基礎設施。")
    ensure_morpheme(cur, "prefix:metro-", "prefix", "metro-", ["metro-"], "母、大（都市）", origin="Greek", memory_tip="源自希臘文「母親」，象徵孕育周遭城鎮的母城大都會。")
    ensure_morpheme(cur, "prefix:radio-", "prefix", "radio-", ["radio-"], "輻射、光線", origin="Latin", memory_tip="如車輪輻條從中心向外四散放射的光線與能量。")
    ensure_morpheme(cur, "prefix:sur-", "prefix", "sur-", ["sur-"], "在…之上、超越（super- 變體）", origin="Latin / French", memory_tip="super- 經法文簡化的變體，象徵高於上方、超越或交出。")
    ensure_morpheme(cur, "prefix:e_fr-", "prefix", "e-", ["e-"], "古法文發音前綴（輔助 st-/sp- 發音）", origin="Old French", memory_tip="古法文遇到 st- 等子音群不易發音時，加在字首的助音母音。")

    ensure_morpheme(cur, "suffix:-ed", "suffix", "-ed", ["-ed"], "形容詞/分詞：呈現…狀態的", origin="Old English", memory_tip="動詞加上 -ed 後轉化為「已經處於該狀態」的形容詞。")
    ensure_morpheme(cur, "suffix:-ing", "suffix", "-ing", ["-ing"], "形容詞/名詞：動作進行或狀態", origin="Old English", memory_tip="表現動作正在持續進行，或將動作化為抽象概念。")
    ensure_morpheme(cur, "suffix:-ite", "suffix", "-ite", ["-ite"], "形容詞/名詞：…的；相關事物", origin="Latin", memory_tip="常見於拉丁分詞演變的形容詞或名詞，表示具有某種性質。")
    ensure_morpheme(cur, "suffix:-cle", "suffix", "-cle", ["-cle"], "名詞：…的小物或器具", origin="Latin", memory_tip="源自拉丁縮小詞尾，象徵小巧的物品或阻礙物。")
    ensure_morpheme(cur, "suffix:-oir", "suffix", "-oir", ["-oir"], "法文名詞後綴：…的場所或容器", origin="French", memory_tip="法文常見名詞結尾，用來指稱盛裝某物或進行某事的場所。")
    ensure_morpheme(cur, "suffix:-ior", "suffix", "-ior", ["-ior"], "名詞後綴：行為、狀態", origin="Latin / French", memory_tip="表示行為表現或外顯狀態的名詞結尾。")
    ensure_morpheme(cur, "suffix:-t", "suffix", "-t", ["-t"], "名詞後綴：行為或結果", origin="Latin", memory_tip="拉丁過去分詞詞幹留下的 -t，將動作凝結成名詞結果。")

    # Update cognate families & French origin notes with vivid single-sentence imagery
    ensure_morpheme(
        cur, "root:cid", "root", "cid/cis", ["cid", "cide", "cis"], "切、決定",
        origin="Latin", memory_tip="刀鋒一刀剪斷的意象，象徵果斷切開猶豫或刪去冗詞。",
    )
    ensure_morpheme(
        cur, "root:fus", "root", "fus/fud", ["fus", "fuse", "fud", "found"], "傾倒、融合",
        origin="Latin", memory_tip="水流傾倒或金屬熔化流動的意象，象徵液體混流或倒回。",
    )
    ensure_morpheme(
        cur, "root:mens", "root", "mens/meas/met", ["mens", "meas", "met", "meter"], "測量",
        origin="Latin / Greek", memory_tip="手持量尺丈量長寬的意象（同 meter 公尺），象徵計算尺度與大小。",
    )
    ensure_morpheme(
        cur, "root:stat", "root", "st/sta/stat/stin/sist", ["st", "sta", "stat", "stin", "sist", "stit", "stabl", "stabil"], "站立、建立、穩定",
        origin="Latin", memory_tip="雙腳站定不動的意象，象徵穩固立足、建立根基或站在對立面。",
    )
    ensure_morpheme(
        cur, "root:tract", "root", "tract/treat", ["tract", "treat"], "拉、拖、吸引",
        origin="Latin / French", memory_tip="如拖拉機牽引拉動的意象（treat 為法文音變），象徵拉近或往後拉回。",
    )
    ensure_morpheme(
        cur, "root:astro", "root", "astr/aster", ["astr", "astro", "aster"], "星星",
        origin="Greek", memory_tip="夜空星辰與星象的意象，古人常將星象好壞與災禍預兆相連。",
    )
    ensure_morpheme(
        cur, "root:chef", "root", "chef/cap/capit", ["chef", "chief", "cap", "capit"], "頭、首領",
        origin="Latin / French", memory_tip="人身之「首」的意象，象徵領袖、開端或最重要的核心。",
    )
    ensure_morpheme(
        cur, "root:sort", "root", "sort", ["sort"], "出去、訴諸（法文來源）",
        origin="French", memory_tip="源自古法文 sortir「走出去」，象徵走出去向人求助或前往去處（與英文種類 sort 無關）。",
    )
    ensure_morpheme(
        cur, "root:tail", "root", "tail/taill", ["tail", "taill"], "切割（法文來源，同 tailor）",
        origin="French", memory_tip="源自法文 tailler「裁剪切割」，與裁縫 tailor 同源（與英文尾巴 tail 無關）。",
    )
    ensure_morpheme(
        cur, "root:nutr", "root", "nutri/nour/nur", ["nutri", "nutr", "nour", "nur"], "營養、滋養、哺育",
        origin="Latin / French", memory_tip="如護士 nurse 細心餵養照料，象徵供給養分、滋養與培育。",
    )
    ensure_morpheme(
        cur, "root:ple", "root", "ple/pli/plen/play", ["ple", "pli", "plen", "play", "ply"], "滿、摺疊",
        origin="Latin / French", memory_tip="摺疊布料或把容器裝滿的意象（display 的 play 源自法文摺疊，非玩耍）。",
    )
    ensure_morpheme(cur, "root:mem", "root", "mem/memor", ["mem", "memor"], "記憶", origin="Latin", memory_tip="在腦海反覆浮現留存的記憶印記。")
    ensure_morpheme(cur, "root:hab", "root", "hab/hav/habil", ["hab", "hav", "habit", "habil"], "持有、居住、適合", origin="Latin", memory_tip="雙手握持並安頓居所的意象，引申為習慣、居住與具備能力。")
    ensure_morpheme(cur, "root:liber", "root", "liber/liver", ["liber", "liver"], "自由、釋放", origin="Latin / French", memory_tip="解開束縛、重獲自由與交遞放行的意象。")
    ensure_morpheme(cur, "root:gen", "root", "gen/gn", ["gen", "gn"], "出生、產生", origin="Latin / Greek", memory_tip="種子萌芽誕生新生命的意象，象徵起源、血統與創造。")
    ensure_morpheme(cur, "root:pos", "root", "pos/pose/post", ["pos", "pose", "post"], "放置", origin="Latin", memory_tip="把物品妥善擺放到定位的動作。")
    ensure_morpheme(cur, "root:lat", "root", "lat", ["lat"], "搬運、提出", origin="Latin", memory_tip="肩挑手提把事物從一處帶到另一處或提出議案。")
    ensure_morpheme(cur, "root:par", "root", "par/pair", ["par", "pair"], "準備、安排", origin="Latin / French", memory_tip="事先把裝備與器具整理備妥的動作。")
    ensure_morpheme(cur, "root:per_cmd", "root", "per/par", ["per", "pir"], "命令、安排", origin="Latin", memory_tip="發號施令並調度安排眾人的統御意象。")
    ensure_morpheme(cur, "root:plod", "root", "plod/plaud", ["plod", "plode", "plaud"], "拍擊、鼓掌", origin="Latin", memory_tip="雙手用力拍擊發出巨大聲響的意象。")
    ensure_morpheme(cur, "root:mor_custom", "root", "mor", ["mor"], "習俗、道德", origin="Latin", memory_tip="眾人長期遵循的風俗習慣與內在道德準則。")
    ensure_morpheme(cur, "root:leas", "root", "leas/lax", ["leas", "lease", "lax"], "放開、鬆開", origin="Latin / French", memory_tip="鬆開緊握的繩索，讓事物得以釋放或出讓。")
    ensure_morpheme(cur, "root:man_stay", "root", "man/main", ["man", "main"], "停留、保持", origin="Latin / French", memory_tip="留在原地不離開、持續保持現狀的意象。")
    ensure_morpheme(cur, "root:mot", "root", "mot/mov/mob", ["mot", "mote", "mov", "mob", "mobil"], "移動", origin="Latin", memory_tip="推動輪軸使物體產生位移與變化的動能意象。")
    ensure_morpheme(cur, "root:res_thing", "root", "res/re", ["res", "re"], "事務、財產（拉丁文 res）", origin="Latin", memory_tip="拉丁文指「真實事務與公共財產」，與字首 re- 不同。")
    ensure_morpheme(cur, "root:publ", "root", "publ/public", ["publ", "public"], "公眾、公開", origin="Latin", memory_tip="面向全體人民、在廣場公開透明的意象。")
    ensure_morpheme(cur, "root:mit", "root", "mit/miss", ["mit", "miss"], "送、發射", origin="Latin", memory_tip="把信使或箭矢派送出去的動作。")
    ensure_morpheme(cur, "root:merg", "root", "merg/mers", ["merg", "merge", "mers"], "浸沒、浮現", origin="Latin", memory_tip="潛入水底再從水面突然浮現出來的動態意象。")
    ensure_morpheme(cur, "root:isol", "root", "isol/insul", ["isol", "insul"], "孤島", origin="Latin / Italian", memory_tip="四周環海、與陸地隔絕的孤立島嶼意象。")
    ensure_morpheme(cur, "root:orient", "root", "orient", ["orient"], "東方、定向", origin="Latin", memory_tip="面向日出的東方辨認方向，象徵定位與導向。")
    ensure_morpheme(cur, "root:quat", "root", "quat/cuss/cue", ["quat", "cuss", "cue"], "搖動、驅離", origin="Latin / French", memory_tip="用力搖動並把目標驅趕脫離險境的動作。")
    ensure_morpheme(cur, "root:templ", "root", "templ", ["templ"], "神殿、觀測", origin="Latin", memory_tip="古羅馬祭司在神殿劃出天區靜心觀測天象的意象。")
    ensure_morpheme(cur, "root:horizon", "root", "horizon", ["horizon"], "地平線、界限", origin="Greek", memory_tip="天空與大地相交的那條水平界線。")
    ensure_morpheme(cur, "root:init", "root", "init/initi", ["init", "initi"], "開始、進入", origin="Latin", memory_tip="跨入大門踏出第一步、開啟新局的意象。")
    ensure_morpheme(cur, "root:allel", "root", "allel", ["allel"], "彼此、相互", origin="Greek", memory_tip="兩條線並肩對望、彼此相互呼應的意象。")
    ensure_morpheme(cur, "root:origin", "root", "origin", ["origin"], "起源", origin="Latin", memory_tip="太陽升起與泉水湧出的源頭意象。")
    ensure_morpheme(cur, "root:card_paper", "root", "card", ["card"], "紙牌、卡片（出牌丟棄）", origin="French", memory_tip="打牌時把手中的一張紙牌丟棄出局的意象。")
    ensure_morpheme(cur, "root:sed", "root", "sed/sid/sess", ["sed", "sid", "side", "sess"], "坐、佔據", origin="Latin", memory_tip="安穩坐下並長久佔據某個席位的意象。")
    ensure_morpheme(cur, "root:illion", "root", "illion", ["illion"], "百萬進位單位尾綴", origin="French / Italian", memory_tip="代表極大數量級的拉丁數字單位尾綴。")
    ensure_morpheme(cur, "root:part", "root", "part", ["part"], "部分、分開", origin="Latin", memory_tip="把整體切分成若干小份的意象。")
    ensure_morpheme(cur, "root:prob", "root", "prob/prov", ["prob", "prov"], "測試、證明", origin="Latin", memory_tip="透過反覆檢驗來驗證真偽與可靠度的過程。")
    ensure_morpheme(cur, "root:mensis", "root", "mensis/mester", ["mensis", "mester"], "月份（與 sex 六合用表六個月）", origin="Latin", memory_tip="源自拉丁文「月亮／月份」，用來計算半年或季節週期。")
    ensure_morpheme(cur, "root:pet", "root", "pet", ["pet"], "追求、爭取", origin="Latin", memory_tip="展翅飛向目標、全力追尋與競爭的動作。")
    ensure_morpheme(cur, "root:mun", "root", "mun", ["mun"], "分享、公共服務", origin="Latin", memory_tip="城牆內居民共同分擔義務與分享資源的社群意象。")
    ensure_morpheme(cur, "root:pan", "root", "pan", ["pan"], "麵包（共食麵包→夥伴）", origin="Latin", memory_tip="圍坐在一起分享麵包的溫暖畫面，象徵同伴與公司夥伴。")
    ensure_morpheme(cur, "root:fac", "root", "fac/fic/fect", ["fac", "fic", "fect"], "做、製造", origin="Latin", memory_tip="雙手實際動工製造或促成結果的動作。")
    ensure_morpheme(cur, "root:phys", "root", "phys", ["phys"], "自然、身體", origin="Greek", memory_tip="探究天地自然法則與人體機能運作的意象。")
    ensure_morpheme(cur, "root:popul", "root", "popul", ["popul"], "人民、大眾", origin="Latin", memory_tip="廣場上聚集的大批民眾與社會大眾。")
    ensure_morpheme(cur, "root:pos_power", "root", "pos/pot", ["pos", "pot"], "能力、力量", origin="Latin", memory_tip="手中握有主導權與實力的強大能量意象。")
    ensure_morpheme(cur, "root:priv", "root", "priv", ["priv"], "私人的", origin="Latin", memory_tip="屬於個人獨享、與公眾隔開的私密空間。")
    ensure_morpheme(cur, "root:path", "root", "path", ["path"], "感受、情感、痛苦", origin="Greek", memory_tip="內心深處產生共鳴、感受喜怒哀樂與病痛的意象。")
    ensure_morpheme(cur, "root:ol", "root", "ol", ["ol"], "生長（同 adult/adolescent）", origin="Latin", memory_tip="植物與生命不斷抽芽長高的生長意象。")
    ensure_morpheme(cur, "root:ministr", "root", "ministr", ["ministr"], "服務、管理", origin="Latin", memory_tip="在旁協助處理政務與提供服務的執事意象。")
    ensure_morpheme(cur, "root:onym", "root", "onym", ["onym"], "名字", origin="Greek", memory_tip="刻在名牌上的稱謂與名字符號。")
    ensure_morpheme(cur, "root:carn", "root", "carn", ["carn"], "肉", origin="Latin", memory_tip="代表血肉之軀與肉食的意象。")
    ensure_morpheme(cur, "root:lev", "root", "lev/val", ["lev", "val"], "舉起、移除、減輕", origin="Latin", memory_tip="用槓桿把重物輕鬆舉起、減輕重量的意象。")
    ensure_morpheme(cur, "root:hedr", "root", "hedr/hedra", ["hedr", "hedra"], "座位、面", origin="Greek", memory_tip="象徵莊嚴的寶座，或幾何體平穩的平面。")
    ensure_morpheme(cur, "root:min", "root", "min", ["min"], "小、減少", origin="Latin", memory_tip="體積微縮或數量逐步減少的意象。")
    ensure_morpheme(cur, "root:rect", "root", "rect/reg", ["rect", "reg"], "引導、筆直", origin="Latin", memory_tip="沿著筆直準繩帶領方向、端正不偏的意象。")
    ensure_morpheme(cur, "root:theos", "root", "theos/thus", ["theos", "thus"], "神（希臘文 theos 音變）", origin="Greek", memory_tip="源自希臘文「神靈」，象徵被神靈感召般的狂熱靈感。")
    ensure_morpheme(cur, "root:equ", "root", "equ/equi", ["equ", "equi"], "相等", origin="Latin", memory_tip="天平兩端高度完全一致的平衡意象。")
    ensure_morpheme(cur, "root:franch", "root", "franch/frank", ["franch", "frank"], "自由、免除", origin="Old French", memory_tip="源自法蘭克人的「自由人」身分，象徵豁免特權與坦率。")
    ensure_morpheme(cur, "root:fer", "root", "fer", ["fer"], "攜帶、承受", origin="Latin", memory_tip="雙手捧著物品搬運傳遞或肩負承受的動作。")
    ensure_morpheme(cur, "root:fin", "root", "fin", ["fin"], "界線、結束", origin="Latin", memory_tip="畫在終點的邊界線，象徵明確界定範圍與完結。")
    ensure_morpheme(cur, "root:polit", "root", "polit", ["polit"], "城市、公民", origin="Greek", memory_tip="古希臘城邦 polis 中參與公共事務的公民生活。")
    ensure_morpheme(cur, "root:pred", "root", "pred", ["pred"], "獵物、掠奪", origin="Latin", memory_tip="猛獸盯緊獵物、發動掠奪追捕的意象。")
    ensure_morpheme(cur, "root:mor_fool", "root", "mor", ["mor"], "愚蠢（希臘文 mōros）", origin="Greek", memory_tip="源自希臘文「愚鈍」，與智慧 soph 對照形成大二生「自以為聰明」。")
    ensure_morpheme(cur, "root:later", "root", "later", ["later"], "側邊", origin="Latin", memory_tip="位在物體左、右兩側邊緣的方位意象。")
    ensure_morpheme(cur, "root:sci", "root", "sci", ["sci"], "知道", origin="Latin", memory_tip="心中明了、清楚掌握知識與是非的覺察力。")
    ensure_morpheme(cur, "root:pedia", "root", "pedia/opedia", ["pedia", "opedia"], "教育、學科（希臘文 paideia）", origin="Greek", memory_tip="源自希臘文「培育孩童學識」，象徵完整知識體系與百科。")
    ensure_morpheme(cur, "root:flor", "root", "flor/flour", ["flor", "flour"], "花", origin="Latin / French", memory_tip="如春天花朵盛開綻放的茂盛繁榮意象。")
    ensure_morpheme(cur, "root:long", "root", "long", ["long"], "長", origin="Latin", memory_tip="時間或距離拉得綿長延伸的意象。")
    ensure_morpheme(cur, "root:aev", "root", "aev/ev", ["aev", "ev"], "生命、時代", origin="Latin", memory_tip="歲月綿延流轉的年代與生命長度意象。")
    ensure_morpheme(cur, "root:magn", "root", "magn/maj/max", ["magn", "maj", "max"], "偉大、大", origin="Latin", memory_tip="氣勢宏偉高大、超越常人的規模意象。")
    ensure_morpheme(cur, "root:med", "root", "med/mid/medi", ["med", "mid", "medi"], "中間", origin="Latin", memory_tip="位處兩端正中央、居中協調的位置。")
    ensure_morpheme(cur, "root:ment", "root", "ment", ["ment"], "心智、精神", origin="Latin", memory_tip="大腦思維與內心意識活動的核心。")
    ensure_morpheme(cur, "root:merc", "root", "merc/merchand", ["merc", "merchand"], "商人、貿易", origin="Latin / French", memory_tip="市集裡買賣貨物、談成交易的商品流通意象。")
    ensure_morpheme(cur, "root:rob", "root", "rob", ["rob"], "橡木、力量（拉丁文 rōbur）", origin="Latin", memory_tip="源自拉丁文橡木，象徵如橡木般堅實硬朗的力量。")
    ensure_morpheme(cur, "root:pol", "root", "pol", ["pol"], "磨光、文雅", origin="Latin", memory_tip="把粗糙表面仔細打磨光亮，象徵文雅有禮。")
    ensure_morpheme(cur, "root:lut", "root", "lut/lav", ["lut", "lav"], "沖洗、弄髒", origin="Latin", memory_tip="水流沖刷帶走或留下一片泥濘汙漬的意象。")
    ensure_morpheme(cur, "root:pun", "root", "pun/pen", ["pun", "pen"], "懲罰", origin="Latin", memory_tip="為過錯付出代價、接受懲戒的意象。")
    ensure_morpheme(cur, "root:qual", "root", "qual", ["qual"], "性質、品質", origin="Latin", memory_tip="用來分辨事物「是什麼樣子」的本質特性。")
    ensure_morpheme(cur, "root:bide", "root", "bide", ["bide"], "停留、等待（古英語 bīdan）", origin="Old English", memory_tip="原地停住守候、安穩忍耐等待的古英語動作。")
    ensure_morpheme(cur, "root:rouse", "root", "rouse", ["rouse"], "喚醒、激起", origin="Middle English", memory_tip="拍打驚起睡夢中的鳥群，象徵喚醒與激發情緒。")
    ensure_morpheme(cur, "root:maze", "root", "maze", ["maze"], "迷宮、困惑", origin="Old English", memory_tip="走進錯綜複雜的迷宮裡感到驚奇又暈頭轉向。")
    ensure_morpheme(cur, "root:logy", "root", "log/logy", ["log", "logy"], "學科、言說", origin="Greek", memory_tip="有條理地講述知識與道理，構成各門專門學科。")

    # =========================================================================
    # 2. Clear all indivisible ('不拆') words
    # =========================================================================
    indivisible_words = [
        "family", "missing", "recent", "mirror", "scissors",
        "theory", "reward", "stress", "ambassador",
    ]
    for w in indivisible_words:
        rows = cur.execute(
            "SELECT id FROM words WHERE is_active = 1 AND word_lower = ?", (w,)
        ).fetchall()
        for (wid,) in rows:
            cur.execute("DELETE FROM word_morphemes WHERE word_id = ?", (wid,))
            cur.execute("UPDATE words SET root_breakdown = NULL WHERE id = ?", (wid,))

    # =========================================================================
    # 3. Apply curated word_morphemes & root_breakdown fixes (P0 + P1 + pending)
    # =========================================================================
    word_updates: dict[str, tuple[list[tuple[str, str]], str]] = {
        # --- P0 approved ---
        "decide": ([("prefix:de-", "de"), ("root:cid", "cide")], "de-(切斷、除去) + cid/cis(切，同 precise/concise)"),
        "remember": ([("prefix:re-", "re"), ("root:mem", "mem")], "re-(再) + mem/memor(記憶)"),
        "report": ([("prefix:re-", "re"), ("root:port", "port")], "re-(帶回) + port(搬運)"),
        "behave": ([("prefix:be-", "be"), ("root:hab", "have")], "be-(使成為) + hab/hav(持有)"),
        "deliver": ([("prefix:de-", "de"), ("root:liber", "liver")], "de-(完全) + liber/liver(自由、釋放)"),
        "display": ([("prefix:dis-", "dis"), ("root:ple", "play")], "dis-(分開) + ple/play(摺疊，非玩耍)"),
        "engine": ([("prefix:in_into-", "en"), ("root:gen", "gine")], "in-/en-(向內) + gen(產生)"),
        "individual": ([("prefix:in-", "in"), ("root:divid", "divid"), ("suffix:-al", "ual")], "in-(不) + divid(分割) + -al(屬於…的)"),
        "propose": ([("prefix:pro-", "pro"), ("root:pos", "pose")], "pro-(向前) + pos/pose(放置)"),
        "record": ([("prefix:re-", "re"), ("root:cord", "cord")], "re-(再) + cord/cour(心)"),
        "refuse": ([("prefix:re-", "re"), ("root:fus", "fuse")], "re-(反、回) + fus/fud(傾倒)"),
        "relate": ([("prefix:re-", "re"), ("root:lat", "lat")], "re-(回) + lat(搬運)"),
        "repair": ([("prefix:re-", "re"), ("root:par", "pair")], "re-(再) + par/pair(準備)"),
        "social": ([("root:socio", "soci"), ("suffix:-al", "al")], "soci(同伴、社會) + -al(屬於…的)"),
        "suppose": ([("prefix:sub-", "sup"), ("root:pos", "pose")], "sub-(在下方) + pos/pose(放置)"),
        "confuse": ([("prefix:con-", "con"), ("root:fus", "fuse")], "con-(共同) + fus/fud(傾倒)"),
        "emperor": ([("prefix:in_into-", "em"), ("root:per_cmd", "per"), ("suffix:-er", "or")], "in-/em-(向內、施於) + per(命令，同 empire) + -or(人)"),
        "explode": ([("prefix:ex-", "ex"), ("root:plod", "plode")], "ex-(向外) + plod(拍擊)"),
        "moral": ([("root:mor_custom", "mor"), ("suffix:-al", "al")], "mor(習俗、道德) + -al(屬於…的)"),
        "opportunity": ([("prefix:ob-", "op"), ("root:port_harbor", "port"), ("suffix:-ity", "ity")], "ob-(朝向) + port(港口) + -ity(性質)"),
        "release": ([("prefix:re-", "re"), ("root:leas", "lease")], "re-(再) + leas/lax(放開)"),
        "remain": ([("prefix:re-", "re"), ("root:man_stay", "main")], "re-(向後、留) + man/main(停留)"),
        "remote": ([("prefix:re-", "re"), ("root:mot", "mote")], "re-(向後、遠離) + mot(移動)"),
        "republic": ([("root:res_thing", "re"), ("root:publ", "public")], "res(事務) + public(公眾)"),
        "significant": ([("root:sign", "sign"), ("suffix:-fy", "ifi"), ("suffix:-ant", "ant")], "sign(記號) + -ify(使變成) + -ant(形容詞)"),
        "technical": ([("root:tech", "tech"), ("suffix:-ic", "ic"), ("suffix:-al", "al")], "tech(技藝) + -ic(與…相關) + -al(形容詞)"),
        "associate": ([("prefix:ad-", "as"), ("root:socio", "soci"), ("suffix:-ate", "ate")], "ad-(朝向) + soci(同伴) + -ate(使…)"),
        "behavior": ([("prefix:be-", "be"), ("root:hab", "hav"), ("suffix:-ior", "ior")], "be-(使成為) + hab/hav(持有) + -ior(名詞)"),
        "compose": ([("prefix:con-", "com"), ("root:pos", "pose")], "con-/com-(共同) + pos/pose(放置)"),
        "contrast": ([("prefix:counter-", "contra"), ("root:stat", "st")], "contra-(相反) + st/sta(站立)"),
        "disaster": ([("prefix:dis-", "dis"), ("root:astro", "aster")], "dis-(不) + aster/astr(星星)"),
        "dismiss": ([("prefix:dis-", "dis"), ("root:mit", "miss")], "dis-(分開) + mit/miss(送)"),
        "emerge": ([("prefix:ex-", "e"), ("root:merg", "merge")], "ex-/e-(向外) + merg(浸沒)"),
        "emergency": ([("prefix:ex-", "e"), ("root:merg", "merg"), ("suffix:-ance", "ency")], "ex-/e-(向外) + merg(浸沒，同 emerge) + -ency(狀態)"),
        "expose": ([("prefix:ex-", "ex"), ("root:pos", "pose")], "ex-(向外) + pos/pose(放置)"),
        "isolate": ([("root:isol", "isol"), ("suffix:-ate", "ate")], "isol(孤島) + -ate(動詞/形容詞)"),
        "measure": ([("root:mens", "meas"), ("suffix:-ure", "ure")], "meas/mens/met(測量) + -ure(行為)"),
        "mischief": ([("prefix:mis-", "mis"), ("root:chef", "chief")], "mis-(錯誤) + chef/cap(頭)"),
        "orientation": ([("root:orient", "orient"), ("suffix:-tion", "ation")], "orient(定向) + -ation(行為/狀態)"),
        "portable": ([("root:port", "port"), ("suffix:-able", "able")], "port(搬運) + -able(能夠…的)"),
        "rescue": ([("prefix:re-", "re"), ("prefix:ex-", "s"), ("root:quat", "cue")], "re-(回、離開) + ex-(向外) + quat/cue(搖動、驅離，經古法文音變)"),
        "retire": ([("prefix:re-", "re"), ("root:tir", "tir")], "re-(向後) + tir(拉、撤離)"),
        "retreat": ([("prefix:re-", "re"), ("root:tract", "treat")], "re-(向後) + tract/treat(拉，法文音變)"),
        "compliment": ([("prefix:con-", "com"), ("root:ple", "pli"), ("suffix:-ment", "ment")], "con-/com-(完全) + ple/pli(滿) + -ment(名詞)"),
        "concede": ([("prefix:con-", "con"), ("root:ced", "cede")], "con-(共同) + ced(走、退讓)"),
        "contemplate": ([("prefix:con-", "con"), ("root:templ", "templ"), ("suffix:-ate", "ate")], "con-(共同) + templ(觀測) + -ate(使…)"),
        "horizontal": ([("root:horizon", "horizon"), ("suffix:-al", "al")], "horizon(地平線) + -al(形容詞)"),
        "initiate": ([("root:init", "initi"), ("suffix:-ate", "ate")], "initi(開始) + -ate(使…)"),
        "legislation": ([("root:leg_law", "legis"), ("root:lat", "lat"), ("suffix:-tion", "ion")], "legis(法律) + lat(提出，同 legislate) + -ion(行為)"),
        "legislative": ([("root:leg_law", "legis"), ("root:lat", "lat"), ("suffix:-ive", "ive")], "legis(法律) + lat(提出，同 legislate) + -ive(形容詞)"),
        "nutrient": ([("root:nutr", "nutri"), ("suffix:-ant", "ent")], "nutri/nour/nur(營養) + -ent(名詞/形容詞)"),
        "nutrition": ([("root:nutr", "nutri"), ("suffix:-tion", "tion")], "nutri/nour/nur(營養) + -tion(名詞)"),
        "parallel": ([("prefix:para-", "par"), ("root:allel", "allel")], "para-(旁邊) + allel(彼此、相互)"),
        "resort": ([("prefix:re-", "re"), ("root:sort", "sort")], "re-(再) + sort(出去、訴諸，法文 sortir 來源)"),
        "retail": ([("prefix:re-", "re"), ("root:tail", "tail")], "re-(再) + tail(切割，法文 tailler 來源，英文同源字 tailor)"),
        "reverse": ([("prefix:re-", "re"), ("root:vers", "vers")], "re-(反、回) + vert/vers(轉向)"),
        "aboriginal": ([("prefix:ab-", "ab"), ("root:origin", "origin"), ("suffix:-al", "al")], "ab-(從…起) + origin(起源) + -al(形容詞)"),
        "abound": ([("prefix:ab-", "ab"), ("root:und", "ound")], "ab-(離開、溢出) + und(波浪)"),
        "convene": ([("prefix:con-", "con"), ("root:ven", "vene")], "con-(共同) + ven/vent(來)"),
        "discard": ([("prefix:dis-", "dis"), ("root:card_paper", "card")], "dis-(除去) + card(紙牌)"),
        "evacuate": ([("prefix:ex-", "e"), ("root:vac", "vacu"), ("suffix:-ate", "ate")], "ex-/e-(向外) + vac/van(空) + -ate(使…)"),
        "inhabit": ([("prefix:in_into-", "in"), ("root:hab", "habit")], "in-(向內) + hab/habit(居住)"),
        "invariably": ([("prefix:in-", "in"), ("root:var", "vari"), ("suffix:-able", "ab"), ("suffix:-ly", "ly")], "in-(不) + var/vari(變化) + -able(能夠…的) + -ly(副詞)"),
        "mobilize": ([("root:mot", "mobil"), ("suffix:-ize", "ize")], "mob/mot(移動) + -ize(使成為)"),
        "obstinate": ([("prefix:ob-", "ob"), ("root:stat", "stin"), ("suffix:-ate", "ate")], "ob-(對抗) + st/sta/stat/stin/sist(站立) + -ate(形容詞)"),
        "posture": ([("root:pos", "post"), ("suffix:-ure", "ure")], "pos/post(放置) + -ure(狀態)"),
        "precede": ([("prefix:pre-", "pre"), ("root:ced", "cede")], "pre-(在…之前) + ced(走)"),
        "rehabilitate": ([("prefix:re-", "re"), ("root:hab", "habil"), ("suffix:-ate", "ate")], "re-(再) + hab/habil(適合、能力) + -ate(使…)"),
        "reside": ([("prefix:re-", "re"), ("root:sed", "side")], "re-(向後、留下) + sed/sid(坐)"),
        "solitary": ([("root:sol", "sol"), ("suffix:-ary", "ary")], "sol/solo(單獨) + -ary(形容詞)"),
        "stabilize": ([("root:stat", "stabil"), ("suffix:-ize", "ize")], "st/sta/stabil(穩定) + -ize(使成為)"),
        "trillion": ([("prefix:tri-", "tr"), ("root:illion", "illion")], "tri-(三) + illion(百萬單位尾綴)"),
        # --- P1 approved ---
        "department": ([("prefix:de-", "de"), ("root:part", "part"), ("suffix:-ment", "ment")], "de-(分開) + part(部分) + -ment(名詞)"),
        "necessary": ([("prefix:non-", "ne"), ("root:ced", "cess"), ("suffix:-ary", "ary")], "ne-(不) + ced/cess(退讓) + -ary(形容詞)"),
        "probable": ([("root:prob", "prob"), ("suffix:-able", "able")], "prob/prov(測試、證明) + -able(能夠…的)"),
        "semester": ([("root:mensis", "mester")], "sex(六) + mensis(月，六個月學期)"),
        "suicide": ([("root:sui", "sui"), ("root:cid", "cide")], "sui(自己) + cid/cis(切)"),
        "competitor": ([("prefix:con-", "com"), ("root:pet", "pet"), ("suffix:-er", "or")], "com-(共同) + pet(追求) + -it-(連接母音) + -or(人)"),
        "ancestor": ([("prefix:ante-", "an"), ("root:ced", "cest"), ("suffix:-er", "or")], "an-(前，ante- 縮寫) + ced/cess(走) + -or(人)"),
        "atom": ([("prefix:a_neg-", "a"), ("root:tom", "tom")], "a-(無、不，希臘否定前綴) + tom(切割)"),
        "capacity": ([("root:cap", "cap"), ("suffix:-ity", "ity")], "cap/capac(容納、抓取) + -ity(名詞)"),
        "communication": ([("prefix:con-", "com"), ("root:mun", "mun"), ("suffix:-ic", "ic"), ("suffix:-tion", "ation")], "com-(共同) + mun(分享、服務) + -ic- + -ation(名詞)"),
        "communicate": ([("prefix:con-", "com"), ("root:mun", "mun"), ("suffix:-ic", "ic"), ("suffix:-ate", "ate")], "com-(共同) + mun(分享、服務) + -ic- + -ate(動詞)"),
        "companion": ([("prefix:con-", "com"), ("root:pan", "pan"), ("suffix:-tion", "ion")], "com-(共同) + pan(麵包，一起吃麵包的人) + -ion(名詞)"),
        "continuous": ([("prefix:con-", "con"), ("root:tain", "tin"), ("suffix:-ous", "uous")], "con-(完全) + tin/tain(保持) + -uous(形容詞)"),
        "distinguish": ([("prefix:dis-", "di"), ("root:stinct", "stingu"), ("suffix:-ish", "ish")], "di-(分開，dis- 變體) + stingu/stinct(刺、標記) + -ish(動詞)"),
        "efficiency": ([("prefix:ex-", "ef"), ("root:fac", "fic"), ("suffix:-ance", "ency")], "ef-(出，ex- 同化) + fic/fac(做) + -ency(名詞)"),
        "establish": ([("prefix:e_fr-", "e"), ("root:stat", "stabl"), ("suffix:-ish", "ish")], "e-(古法文發音前綴) + st/stabl/stabil(穩固、站立) + -ish(動詞)"),
        "exaggerate": ([("prefix:ex-", "ex"), ("root:agger", "agger"), ("suffix:-ate", "ate")], "ex-(向上、出來) + agger(堆積) + -ate(動詞)"),
        "obstacle": ([("prefix:ob-", "ob"), ("root:stat", "sta"), ("suffix:-cle", "cle")], "ob-(擋在前面) + sta(站立) + -cle(物品)"),
        "participation": ([("root:part", "part"), ("root:cap", "icip"), ("suffix:-tion", "ation")], "part(部分) + cip/cap(拿取) + -ation(名詞)"),
        "physicist": ([("root:phys", "phys"), ("suffix:-ic", "ic"), ("suffix:-ist", "ist")], "phys(自然、身體) + -ic(學科) + -ist(專家)"),
        "popularity": ([("root:popul", "popul"), ("suffix:-ary", "ar"), ("suffix:-ity", "ity")], "popul(人民、大眾) + -ar(形容詞) + -ity(名詞)"),
        "possess": ([("root:pos_power", "pos"), ("root:sed", "sess")], "pos/pot(力量) + sess/sed(坐、佔據)"),
        "pregnancy": ([("prefix:pre-", "pre"), ("root:gen", "gn"), ("suffix:-ance", "ancy")], "pre-(在…之前) + gn/gen(出生、產生) + -ancy(名詞)"),
        "privilege": ([("root:priv", "priv"), ("root:leg_law", "leg")], "priv(私人的) + leg/lex(法律)"),
        "publish": ([("root:publ", "publ"), ("suffix:-ish", "ish")], "publ(公開的、大眾) + -ish(動詞)"),
        "sympathetic": ([("prefix:sym-", "sym"), ("root:path", "path"), ("suffix:-ic", "ic")], "sym-(共同) + path(感受、痛苦) + -etic(形容詞)"),
        "tendency": ([("root:tend", "tend"), ("suffix:-ance", "ency")], "tend(伸展、趨向) + -ency(名詞)"),
        "vegetarian": ([("root:veget", "veget"), ("suffix:-ary", "ar"), ("suffix:-ian", "ian")], "veget(植物、生長) + -ar + -ian(…的人)"),
        "abolish": ([("prefix:ab-", "ab"), ("root:ol", "ol"), ("suffix:-ish", "ish")], "ab-(離開、去除) + ol(生長) + -ish(動詞)"),
        "administrator": ([("prefix:ad-", "ad"), ("root:ministr", "ministr"), ("suffix:-ate", "at"), ("suffix:-er", "or")], "ad-(朝向) + ministr(服務、管理) + -ate + -or(人)"),
        "anonymous": ([("prefix:a_neg-", "an"), ("root:onym", "onym"), ("suffix:-ous", "ous")], "an-(無、不) + onym(名字) + -ous(形容詞)"),
        "arouse": ([("prefix:a-", "a"), ("root:rouse", "rouse")], "a-(向上、使…) + rouse(喚醒)"),
        "carnival": ([("root:carn", "carn"), ("root:lev", "val")], "carn(肉) + lev/val(移除、告別吃肉)"),
        "cathedral": ([("prefix:cata-", "cat"), ("root:hedr", "hedr"), ("suffix:-al", "al")], "cata-(向下) + hedra(座位) + -al(形容詞)"),
        "corporate": ([("root:corp", "corp"), ("suffix:-ate", "ate")], "corp/corpor(身體、團體) + -ate(形容詞)"),
        "diminish": ([("prefix:de-", "di"), ("root:min", "min"), ("suffix:-ish", "ish")], "di-(向下，de- 音變) + min(小) + -ish(動詞)"),
        "directory": ([("prefix:dis-", "di"), ("root:rect", "rect"), ("suffix:-ary", "ory")], "di-(分開) + rect/reg(引導) + -ory(場所/名錄)"),
        "enthusiastic": ([("prefix:en-", "en"), ("root:theos", "thus"), ("suffix:-ist", "ast"), ("suffix:-ic", "ic")], "en-(在…之內) + thus/theos(神) + -ast(人) + -ic(形容詞)"),
        "epidemic": ([("prefix:epi-", "epi"), ("root:demo", "dem"), ("suffix:-ic", "ic")], "epi-(在…之間) + dem(人民) + -ic(形容詞/名詞)"),
        "equivalent": ([("root:equ", "equ"), ("root:val", "val"), ("suffix:-ant", "ent")], "equi-(相等) + val/vail(價值) + -ent(形容詞)"),
        "erect": ([("prefix:ex-", "e"), ("root:rect", "rect")], "e-(向外、向上) + rect(直立、筆直)"),
        "franchise": ([("root:franch", "franch"), ("suffix:-ize", "ise")], "franch(自由、免除) + -ise(名詞)"),
        "incentive": ([("prefix:in_into-", "in"), ("root:cant", "cent"), ("suffix:-ive", "ive")], "in-(向內、對…) + cant/cent(唱、定調) + -ive(名詞)"),
        "incorporate": ([("prefix:in_into-", "in"), ("root:corp", "corp"), ("suffix:-ate", "ate")], "in-(進入、納入) + corp/corpor(身體、團體) + -ate(動詞)"),
        "indifferent": ([("prefix:in-", "in"), ("prefix:dis-", "dif"), ("root:fer", "fer"), ("suffix:-ant", "ent")], "in-(不) + dif-(分開) + fer(攜帶) + -ent(形容詞)"),
        "indigenous": ([("prefix:in_into-", "in"), ("root:gen", "gen"), ("suffix:-ous", "ous")], "indi-(在…之內，通 in-) + gen(出生、產生) + -ous(形容詞)"),
        "infinite": ([("prefix:in-", "in"), ("root:fin", "fin"), ("suffix:-ite", "ite")], "in-(不、無) + fin(界線) + -ite(形容詞)"),
        "infrastructure": ([("prefix:infra-", "infra"), ("root:struct", "struct"), ("suffix:-ure", "ure")], "infra-(在…之下、基礎) + struct(建造) + -ure(名詞)"),
        "metropolitan": ([("prefix:metro-", "metro"), ("root:polit", "polit"), ("suffix:-ian", "an")], "metro-(母、大都市) + polit(城市、公民) + -an(形容詞)"),
        "predator": ([("root:pred", "pred"), ("suffix:-ate", "at"), ("suffix:-er", "or")], "pred(獵物、掠奪) + -ate + -or(人/動物)"),
        "presumably": ([("prefix:pre-", "pre"), ("root:sume", "sum"), ("suffix:-able", "ab"), ("suffix:-ly", "ly")], "pre-(在…之前) + sum/sumpt(拿取、認定) + -able + -ly(副詞)"),
        "reservoir": ([("prefix:re-", "re"), ("root:serv", "serv"), ("suffix:-oir", "oir")], "re-(向後、保留) + serv(保存) + -oir(法文場所後綴)"),
        "sophisticated": ([("root:soph", "soph"), ("suffix:-ist", "ist"), ("suffix:-ic", "ic"), ("suffix:-ate", "at"), ("suffix:-ed", "ed")], "soph(智慧) + -ist + -ic + -ate + -ed(形容詞)"),
        "sophomore": ([("root:soph", "soph"), ("root:mor_fool", "mor")], "soph(智慧) + mor(愚蠢，字面意「聰明＋愚蠢」→大二生)"),
        "sponsorship": ([("root:spond", "spons"), ("suffix:-er", "or"), ("suffix:-ship", "ship")], "spons(承諾) + -or(人，sponsor) + -ship(身分/關係)"),
        "undoubtedly": ([("prefix:un-", "un"), ("root:dub", "doubt"), ("suffix:-ed", "ed"), ("suffix:-ly", "ly")], "un-(不) + doubt(懷疑) + -ed + -ly(副詞)"),
        "abide": ([("prefix:a-", "a"), ("root:bide", "bide")], "a-(加強、持續) + bide(停留、等待)"),
        "accordingly": ([("prefix:ad-", "ac"), ("root:cord", "cord"), ("suffix:-ing", "ing"), ("suffix:-ly", "ly")], "ac-(朝向、一致) + cord(心) + -ing + -ly(副詞)"),
        "avert": ([("prefix:ab-", "a"), ("root:vers", "vert")], "a-/ab-(離開) + vert/vers(轉向)"),
        "bilateral": ([("prefix:bi-", "bi"), ("root:later", "later"), ("suffix:-al", "al")], "bi-(二、雙) + later(側邊) + -al(形容詞)"),
        "conscientious": ([("prefix:con-", "con"), ("root:sci", "sci"), ("suffix:-ant", "ent"), ("suffix:-ous", "ious")], "con-(完全) + sci(知道) + -ent + -ious(充滿…的)"),
        "definitive": ([("prefix:de-", "de"), ("root:fin", "fin"), ("suffix:-ite", "it"), ("suffix:-ive", "ive")], "de-(完全、劃出) + fin(界線) + -it + -ive(形容詞)"),
        "diversion": ([("prefix:dis-", "di"), ("root:vers", "vers"), ("suffix:-tion", "ion")], "di-(分開、轉開) + vers(轉向) + -ion(名詞)"),
        "encyclopedia": ([("prefix:en-", "en"), ("root:cycl", "cycl"), ("root:pedia", "opedia")], "en-(在…之內) + cycl(圓圈、循環) + opedia(教育、學科)"),
        "esteem": ([("root:aestim", "esteem")], "esteem/aestim(珍視、評估，與 estimate 同源)"),
        "evoke": ([("prefix:ex-", "e"), ("root:voc", "voke")], "e-(向外，ex- 變體) + voc/voke(喊叫)"),
        "flourish": ([("root:flor", "flour"), ("suffix:-ish", "ish")], "flour/flor(花) + -ish(動詞，如花盛開→繁榮)"),
        "legislator": ([("root:leg_law", "legis"), ("root:lat", "lat"), ("suffix:-er", "or")], "legis(法律) + lat(搬運、提出) + -or(人)"),
        "longevity": ([("root:long", "long"), ("root:aev", "ev"), ("suffix:-ity", "ity")], "long(長) + ev/aev(生命、時代) + -ity(名詞)"),
        "majesty": ([("root:magn", "maj"), ("suffix:-ity", "ty")], "maj/magn(偉大) + -ty(名詞)"),
        "medieval": ([("root:med", "medi"), ("root:aev", "ev"), ("suffix:-al", "al")], "medi/med(中間) + ev/aev(時代) + -al(形容詞)"),
        "mentality": ([("root:ment", "ment"), ("suffix:-al", "al"), ("suffix:-ity", "ity")], "ment(心智) + -al(mental) + -ity(名詞)"),
        "merchandise": ([("root:merc", "merchand"), ("suffix:-ize", "ise")], "merchand/merc(商人、貿易) + -ise(名詞/動詞)"),
        "nourish": ([("root:nutr", "nour"), ("suffix:-ish", "ish")], "nour/nutri(滋養、哺育) + -ish(動詞)"),
        "radioactive": ([("prefix:radio-", "radio"), ("root:act", "act"), ("suffix:-ive", "ive")], "radio-(輻射) + act(行動、作用) + -ive(形容詞)"),
        "respective": ([("prefix:re-", "re"), ("root:spect", "spect"), ("suffix:-ive", "ive")], "re-(回、各自) + spect(看) + -ive(形容詞)"),
        "restraint": ([("prefix:re-", "re"), ("root:strict", "strain"), ("suffix:-t", "t")], "re-(向後、拉回) + strain/strict(拉緊) + -t(名詞)"),
        "robust": ([("root:rob", "rob")], "rob(橡木、力量) + -ust(形容詞，如橡木般強健)"),
        "simplicity": ([("root:simple", "simpl"), ("suffix:-ic", "ic"), ("suffix:-ity", "ity")], "simpl(單一、簡單) + -ic + -ity(名詞)"),
        "stationery": ([("root:stat", "stat"), ("suffix:-tion", "ion"), ("suffix:-er", "er"), ("suffix:-y", "y")], "station(固定攤位) + -er(人) + -y(場所/文具，用 e 區分 stationary)"),
        "telecommunications": ([("prefix:tele-", "tele"), ("root:commun", "commun"), ("suffix:-ic", "ic"), ("suffix:-tion", "ation")], "tele-(遠距離) + commun(共同) + -ic + -ation(行為) + -s"),
        "vitality": ([("root:viv", "vit"), ("suffix:-al", "al"), ("suffix:-ity", "ity")], "vit/viv(生命) + -al(vital) + -ity(名詞)"),
        "polite": ([("root:pol", "pol"), ("suffix:-ite", "ite")], "pol(磨光、文雅) + -ite(形容詞)"),
        "pollute": ([("prefix:pro-", "pol"), ("root:lut", "lut")], "por-/pro-(向前、徹底) + lut(沖洗、弄髒)"),
        "punish": ([("root:pun", "pun"), ("suffix:-ish", "ish")], "pun(懲罰) + -ish(動詞)"),
        "quality": ([("root:qual", "qual"), ("suffix:-ity", "ity")], "qual(性質) + -ity(名詞)"),
        "technology": ([("root:tech", "tech"), ("root:logy", "logy")], "tech(技藝) + -no- + logy(學科)"),
        "victory": ([("root:vinc", "vict"), ("suffix:-ary", "ory")], "vinc/vict(征服、勝利) + -ory(名詞)"),
        "opposite": ([("prefix:ob-", "op"), ("root:pos", "pos"), ("suffix:-ite", "ite")], "ob-(對向) + pos(放置) + -ite(形容詞)"),
        "appetite": ([("prefix:ad-", "ap"), ("root:pet", "pet"), ("suffix:-ite", "ite")], "ad-(朝向) + pet(追求) + -ite(名詞)"),
        "avoid": ([("prefix:a-", "a"), ("root:vac", "void")], "a-(離開) + void/vac(空)"),
        "finish": ([("root:fin", "fin"), ("suffix:-ish", "ish")], "fin(界線、結束) + -ish(動詞)"),
        "amaze": ([("prefix:a-", "a"), ("root:maze", "maze")], "a-(使陷入) + maze(迷宮、困惑)"),
        "ashamed": ([("prefix:a-", "a"), ("suffix:-ed", "ed")], "a-(處於…狀態) + shame(羞恥) + -ed(形容詞)"),
        "international": ([("prefix:inter-", "inter"), ("suffix:-al", "al")], "inter-(在…之間) + nation(國家) + -al(形容詞)"),
        "personality": ([("suffix:-al", "al"), ("suffix:-ity", "ity")], "personal(person + -al) + -ity(性質)"),
        "terrorist": ([("root:terr_fear", "terr"), ("suffix:-er", "or"), ("suffix:-ist", "ist")], "terror(terr 恐懼 + -or) + -ist(人)"),
        "terrorism": ([("root:terr_fear", "terr"), ("suffix:-er", "or"), ("suffix:-ism", "ism")], "terror(terr 恐懼 + -or) + -ism(主義)"),
    }

    updated_words = 0
    for w, (pieces, breakdown) in word_updates.items():
        updated_words += set_word_morphemes(cur, w, pieces, breakdown)

    # Standalone-base-word breakdown text updates (Tier 1 verifiedStemMap handles UI tree)
    breakdown_only: dict[str, str] = {
        "useful": "use(使用) + -ful(充滿…的)",
        "user": "use(使用) + -er(做…的人)",
        "lawful": "law(法律) + -ful(充滿…的)",
        "sexy": "sex(性感) + -y(…的)",
        "racism": "race(種族) + -ism(主義)",
        "original": "origin(起源) + -al(屬於…的)",
        "indoor": "in-(向內) + door(門)",
        "saucer": "sauce(醬汁) + -er(器物)",
        "tourism": "tour(旅遊) + -ism(主義／產業)",
        "conventional": "convention(慣例：con- + vent + -ion) + -al(屬於…的)",
        "endanger": "en-(使處於) + danger(危險)",
        "greasy": "grease(油脂) + -y(充滿…的)",
        "prosperity": "prosper(繁榮：pro- + sper 希望) + -ity(性質)",
        "prosperous": "prosper(繁榮：pro- + sper 希望) + -ous(充滿…的)",
        "shady": "shade(陰影) + -y(充滿…的)",
        "activist": "active(積極的：act + -ive) + -ist(從事者)",
        "likelihood": "likely(可能的) + -hood(狀態／性質)",
        "journalism": "journal(日誌：journ + -al) + -ism(行業／學科)",
        "journalist": "journal(日誌：journ + -al) + -ist(工作者)",
        "outnumber": "out-(超過) + number(數量)",
        "overhear": "over-(在上方／無意中) + hear(聽)",
        "enable": "en-(使成為) + able(能夠)",
        "correspond": "con-/cor-(共同) + respond(回答)",
        "equalize": "equal(equ + -al 相等) + -ize(使成為)",
        "distinguished": "distinguish(di- + stingu + -ish) + -ed(形容詞)",
        "supposedly": "supposed(suppose + -ed) + -ly(副詞)",
        "aloud": "a-(在…狀態) + loud(大聲的)",
        "alive": "a-(在…狀態) + life(生命，f 音變為 v)",
        "arise": "a-(向上、起來) + rise(升起)",
        "astray": "a-(在…狀態) + stray(迷路)",
        "across": "a-(在…上) + cross(交叉)",
        "aboard": "a-(在…上) + board(船舷)",
        "alike": "a-(在…狀態) + like(相似)",
        "aside": "a-(在…旁) + side(側邊)",
        "awake": "a-(向上) + wake(醒來)",
        "awaken": "awake(醒著) + -en(使變得)",
        "abroad": "a-(在…狀態) + broad(寬廣、國外)",
        "along": "a-(沿著) + long(長)",
        "around": "a-(在…周圍) + round(圓)",
        "apart": "a-(離開) + part(部分)",
        "later": "late(晚的) + -er(更…)",
        "meaningful": "meaning(mean + -ing 意義) + -ful(充滿…的)",
        "surrender": "sur-(交出，super- 變體) + render(給予、交還)",
        "onto": "on(在…上) + to(向、到)",
        "airplane": "air(空氣) + plane(平面／機翼)",
    }
    for w, bd in breakdown_only.items():
        set_word_breakdown_only(cur, w, bd)

    # =========================================================================
    # 4. Populate all 154 appendix example sentences
    # =========================================================================
    app_rows = cur.execute(
        """
        SELECT id, word_key, word, zh_meaning
        FROM words
        WHERE is_active = 1 AND appendix_category IS NOT NULL
        """
    ).fetchall()
    app_filled = 0
    for wid, wkey, word, zh in app_rows:
        ex_en, ex_zh = get_appendix_example(wkey, word, zh)
        cur.execute(
            "UPDATE words SET example_en = ?, example_zh = ? WHERE id = ?",
            (ex_en, ex_zh, wid),
        )
        app_filled += 1

    # =========================================================================
    # 5. Recalculate morphemes.word_count & prune zero-count orphan morphemes
    # =========================================================================
    cur.execute(
        """
        UPDATE morphemes
        SET word_count = (
            SELECT COUNT(DISTINCT word_id)
            FROM word_morphemes
            WHERE word_morphemes.morpheme_id = morphemes.id
        )
        """
    )
    # Keep essential prefixes/suffixes referenced by Dart verifiedStemMap even if 0 direct links
    keep_keys = {
        "prefix:a-", "prefix:a_neg-", "prefix:in-", "prefix:in_into-", "prefix:en-", "prefix:con-",
        "prefix:out-", "prefix:over-", "prefix:sur-", "suffix:-ed", "suffix:-en",
        "suffix:-er", "suffix:-ful", "suffix:-hood", "suffix:-ism", "suffix:-ist",
        "suffix:-ity", "suffix:-ize", "suffix:-ly", "suffix:-ous", "suffix:-y",
        "suffix:-al", "root:port", "root:port_harbor", "root:serv", "root:serv_serve",
        "root:temp", "root:temp_temper", "root:leg", "root:leg_law",
    }
    orphans = [
        r[0]
        for r in cur.execute(
            "SELECT morpheme_key FROM morphemes WHERE word_count = 0"
        ).fetchall()
        if r[0] not in keep_keys
    ]
    for ok in orphans:
        cur.execute("DELETE FROM morphemes WHERE morpheme_key = ?", (ok,))

    conn.commit()

    # =========================================================================
    # 6. Full automated integrity verification
    # =========================================================================
    dangling = cur.execute(
        "SELECT COUNT(*) FROM word_morphemes WHERE morpheme_id NOT IN (SELECT id FROM morphemes)"
    ).fetchone()[0]
    bad_spans = 0
    overlaps = 0
    for wid, wl in cur.execute("SELECT id, word_lower FROM words WHERE is_active = 1").fetchall():
        spans = cur.execute(
            "SELECT span_start, span_end, order_index FROM word_morphemes WHERE word_id = ? ORDER BY order_index",
            (wid,),
        ).fetchall()
        prev_end = -1
        for i, (s, e, oi) in enumerate(spans):
            if s is not None and e is not None:
                if s < 0 or e > len(wl) or s >= e:
                    bad_spans += 1
                if s < prev_end:
                    overlaps += 1
                prev_end = e

    missing_en = cur.execute(
        "SELECT COUNT(*) FROM words WHERE is_active = 1 AND (example_en IS NULL OR TRIM(example_en) = '')"
    ).fetchone()[0]
    missing_zh = cur.execute(
        "SELECT COUNT(*) FROM words WHERE is_active = 1 AND (example_zh IS NULL OR TRIM(example_zh) = '')"
    ).fetchone()[0]

    w_total = cur.execute("SELECT COUNT(*) FROM words WHERE is_active = 1").fetchone()[0]
    m_total = cur.execute("SELECT COUNT(*) FROM morphemes").fetchone()[0]
    wm_total = cur.execute("SELECT COUNT(*) FROM word_morphemes").fetchone()[0]

    print(f"Done! Updated {updated_words} word rows, filled {app_filled} appendix examples, pruned {len(orphans)} zero-count orphans.")
    print(f"DB totals: words={w_total}, morphemes={m_total}, word_morphemes={wm_total}")
    print(f"Integrity: dangling={dangling}, bad_spans={bad_spans}, overlaps={overlaps}, missing_en={missing_en}, missing_zh={missing_zh}")
    assert dangling == 0, f"Dangling morphemes: {dangling}"
    assert bad_spans == 0, f"Bad spans: {bad_spans}"
    assert overlaps == 0, f"Overlapping spans: {overlaps}"
    assert missing_en == 0 and missing_zh == 0, f"Missing examples: en={missing_en}, zh={missing_zh}"


if __name__ == "__main__":
    main()
