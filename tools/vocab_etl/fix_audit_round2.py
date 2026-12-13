"""Apply Round 2 data quality fixes across words, morphemes, word_morphemes, and examples."""
from __future__ import annotations

import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"


def _get_morpheme_id(cur: sqlite3.Cursor, morpheme_key: str) -> int:
    row = cur.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (morpheme_key,)).fetchone()
    if not row:
        raise RuntimeError(f"Expected morpheme_key not found: {morpheme_key}")
    return row[0]


def _upsert_morpheme(
    cur: sqlite3.Cursor,
    *,
    morpheme_key: str,
    mtype: str,
    canonical_form: str,
    variants: list[str],
    meaning_zh: str,
    meaning_en: str,
    origin: str,
    memory_tip: str,
) -> int:
    row = cur.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (morpheme_key,)).fetchone()
    vjson = json.dumps(variants, ensure_ascii=False)
    if row:
        cur.execute(
            """
            UPDATE morphemes
            SET type = ?, canonical_form = ?, variants_json = ?,
                meaning_zh = ?, meaning_en = ?, origin = ?, memory_tip = ?
            WHERE id = ?
            """,
            (mtype, canonical_form, vjson, meaning_zh, meaning_en, origin, memory_tip, row[0]),
        )
        return row[0]
    cur.execute(
        """
        INSERT INTO morphemes (
            morpheme_key, type, canonical_form, variants_json,
            meaning_zh, meaning_en, origin, memory_tip, word_count
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)
        """,
        (morpheme_key, mtype, canonical_form, vjson, meaning_zh, meaning_en, origin, memory_tip),
    )
    return cur.lastrowid


def _replace_word_morphemes(
    cur: sqlite3.Cursor,
    word_key: str,
    spans: list[tuple[str, int, str, int, int]],
    root_breakdown: str,
) -> None:
    row = cur.execute("SELECT id, word FROM words WHERE word_key = ?", (word_key,)).fetchone()
    if not row:
        raise RuntimeError(f"Expected word_key not found: {word_key}")
    word_id, word_text = row
    cur.execute("DELETE FROM word_morphemes WHERE word_id = ?", (word_id,))
    for mkey, order_idx, matched_surface, start, end in spans:
        sliced = word_text[start:end].lower()
        if sliced != matched_surface.lower():
            raise RuntimeError(
                f"Span mismatch for {word_key}: {word_text}[{start}:{end}]={sliced!r} != {matched_surface!r}"
            )
        mid = _get_morpheme_id(cur, mkey)
        cur.execute(
            """
            INSERT INTO word_morphemes (
                word_id, morpheme_id, order_index, matched_surface, span_start, span_end
            ) VALUES (?, ?, ?, ?, ?, ?)
            """,
            (word_id, mid, order_idx, matched_surface, start, end),
        )
    cur.execute("UPDATE words SET root_breakdown = ? WHERE id = ?", (root_breakdown, word_id))


def _swap_word_morpheme(cur: sqlite3.Cursor, word_key: str, old_mkey: str, new_mkey: str) -> None:
    row = cur.execute("SELECT id FROM words WHERE word_key = ?", (word_key,)).fetchone()
    if not row:
        raise RuntimeError(f"Expected word_key not found: {word_key}")
    word_id = row[0]
    old_id = _get_morpheme_id(cur, old_mkey)
    new_id = _get_morpheme_id(cur, new_mkey)
    cur.execute(
        "UPDATE OR IGNORE word_morphemes SET morpheme_id = ? WHERE word_id = ? AND morpheme_id = ?",
        (new_id, word_id, old_id),
    )
    cur.execute("DELETE FROM word_morphemes WHERE word_id = ? AND morpheme_id = ?", (word_id, old_id))


def _merge_morpheme(cur: sqlite3.Cursor, old_key: str, target_key: str) -> int:
    old_row = cur.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (old_key,)).fetchone()
    target_row = cur.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (target_key,)).fetchone()
    if not old_row or not target_row:
        return 0
    old_id, target_id = old_row[0], target_row[0]
    cur.execute(
        "UPDATE OR IGNORE word_morphemes SET morpheme_id = ? WHERE morpheme_id = ?",
        (target_id, old_id),
    )
    cur.execute("DELETE FROM word_morphemes WHERE morpheme_id = ?", (old_id,))
    cur.execute("DELETE FROM morphemes WHERE id = ?", (old_id,))
    return 1


def _fix_kk_stress(kk: str, ipa: str) -> str:
    new_kk = kk
    # 1. Fix [ɡˈ -> [ˈɡ and internal ɡˈ -> ˈɡ only when IPA has ˈɡ
    if new_kk.startswith("[ɡˈ"):
        new_kk = "[ˈɡ" + new_kk[3:]
    if "ɡˈ" in new_kk and "ˈɡ" in ipa:
        new_kk = new_kk.replace("ɡˈ", "ˈɡ")

    # 2. Fix CˌV split onset when IPA places ˌ before consonant(s)
    clusters = (
        "str", "tʃ", "dʒ", "θr", "st", "tr", "dr", "pr", "br", "kr", "gr", "ɡr",
        "fr", "pl", "bl", "kl", "gl", "ɡl", "fl", "sk", "sp", "sm", "sn", "sw", "tw", "kw",
    )
    m = re.search(r"([bcdfghjklmnpqrstvwxyzɡŋʃʒθð])ˌ([aeiouəɚɝæɑɔɛɪʊʌ])", new_kk)
    if m and "ˌ" in ipa:
        # Check if IPA has ˌ before a consonant (not right before the vowel)
        ipa_has_c_before_sec = bool(re.search(r"[bcdfghjklmnpqrstvwxyzɡŋʃʒθðɹ]ˌ[aeiouəɚɝæɑɔɛɪʊʌ]", ipa))
        if not ipa_has_c_before_sec:
            idx = m.start()
            # Check for 2- or 3-char onset cluster ending at idx+1
            onset = m.group(1)
            for cl in clusters:
                cl_len = len(cl)
                start_pos = idx + 1 - cl_len
                if start_pos >= 1 and new_kk[start_pos : idx + 1] == cl:
                    # Only shift entire cluster if IPA also has ˌ before this cluster (using ɹ/r normalization)
                    cl_ipa = cl.replace("r", "ɹ")
                    if f"ˌ{cl}" in ipa or f"ˌ{cl_ipa}" in ipa:
                        onset = cl
                        break
            onset_start = idx + 1 - len(onset)
            new_kk = new_kk[:onset_start] + "ˌ" + onset + new_kk[idx + 2 :]
    return new_kk


def apply_fixes(db_path: Path = DB_PATH) -> dict[str, int]:
    conn = sqlite3.connect(str(db_path))
    cur = conn.cursor()
    stats: dict[str, int] = {}

    try:
        # =====================================================================
        # SECTION A: zh_meaning & en_definition fixes
        # =====================================================================
        zh_fixes: dict[str, str] = {
            "mass::n": "[n.] 大量，群眾，質量；[adj.] 大規模的",
            "procedure::n": "[n.] 程序，手續，步驟",
            "respondent::n": "[n.] 應答者，調查對象；被告",
            "event::n": "[n.] 事件，大事，競賽項目",
            "item::n": "[n.] 項目，條款，一則（訊息）",
            "internet::n": "[n.] 網際網路",
            "menu::n": "[n.] 菜單，選單",
            "support::n_v": "[n.] 支持，支援；[v.] 支撐，支持，撫養",
            "endorse::v_n": "[v.] 支持，贊同，背書",
            "favor::n_v": "[n.] 好意，恩惠，喜愛；[v.] 支持，偏愛",
            "back::adv_n_v_adj": "[adv.] 向後地；[n.] 背部；[v.] 支持；[adj.] 後面的",
            "carry::v": "[v.] 攜帶，運送，支撐，傳送",
            "finger::n_v": "[n.] 手指；[v.] 用手指觸摸",
            "touch::n_v": "[v.] 觸碰；感動；涉及；[n.] 觸覺，觸碰；聯絡；風格",
            "connect::v": "[v.] 連接，結合，聯絡",
            "connection::n": "[n.] 連接，關係，關聯",
            "couple::n_v": "[n.] 一對，夫妻，幾個；[v.] 結合，連接",
            "join::v_n": "[v.] 參加，加入，連接；[n.] 連接點",
            "junction::n": "[n.] 連接處，會合處，交叉點",
            "neighborhood::n": "[n.] 鄰近地區，社區",
            "document::n_v": "[n.] 文件，檔案；[v.] 記錄，用文件證明",
            "paper::n_v": "[n.] 紙，報紙，文件；[v.] 用紙糊牆",
            "documentary::n_adj": "[n.] 紀錄片；[adj.] 記錄的，文件的",
            "community::n": "[n.] 社區，社群，共同體",
            "data::n": "[n.] 資料，數據",
            "declaration::n": "[n.] 宣言，宣告，聲明",
            "device::n": "[n.] 裝置，設備，器具",
            "image::n": "[n.] 影像，形象，圖像",
            "owner::n": "[n.] 所有人，物主",
            "proclaim::v": "[v.] 宣布，宣告，聲明",
            "store::n_v": "[n.] 商店，儲存；[v.] 儲存，儲藏",
            "user::n": "[n.] 使用者，用戶",
            "vowel::n": "[n.] 母音",
            "warrant::n": "[n.] 搜索令；授權書；正當理由；[v.] 保證；使有正當理由",
            "row::n_v": "[n.] 排、行、爭吵；[v.] 划船、排成行",
            "click::v_n": "[v.] 發出短促輕響、點選；[n.] 喀噠聲、點選",
            "online::adj": "[adj.] 線上的，網路上的",
            "develop::v_n": "[v.] 發展，發育；沖洗相片",
            "bass::n_adj": "[n.] 低沉的聲音，男低音；[adj.] 低音的",
            "upward::adj": "[adj.] 向上的",
            "upward::adv": "[adv.] 向上地",
            "medium::adj": "[adj.] 中等的，適中的",
            "medium::n": "[n.] 媒體，方法，媒介",
            "capital::n": "[n.] 資本，資金",
        }
        for wkey, zh in zh_fixes.items():
            cur.execute("UPDATE words SET zh_meaning = ? WHERE word_key = ?", (zh, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"zh_fixes failed for {wkey}")
        stats["zh_fixes"] = len(zh_fixes)

        en_def_fixes: dict[str, str] = {
            "transport::n_v": "The movement of people or goods from one place to another, or to carry them.",
            "appendix:pos_terms::auxiliary": "A verb (such as be, do, have, can, or will) used with a main verb to express tense, mood, or voice.",
            "appendix:religions::taoism": "A traditional Chinese philosophical and religious tradition attributed to Lao-tzu, emphasizing living in harmony with the Tao (the Way).",
            "appendix:countries_regions::russia": "A federation in northeastern Europe and northern Asia; the largest country in the world by land area.",
            "appendix:countries_regions::singapore": "An island city-state in Southeast Asia at the southern tip of the Malay Peninsula; one of the world's major ports.",
            "appendix:continents::australia": "The smallest continent, located in the Southern Hemisphere between the Indian Ocean and the Pacific Ocean.",
            "appendix:countries_regions::taiwan": "An island in East Asia located off the southeastern coast of mainland China.",
            "muse::n": "A person or source of inspiration for creative artists, writers, or poets.",
            "anticipation::n": "The feeling of excitement or expectation about something that is going to happen.",
            "beforehand::adv": "In advance; earlier than a particular time or event.",
            "fairly::adv": "To a moderate or reasonably high degree, though not completely.",
            "upward::adv": "Toward a higher place, level, or amount.",
        }
        for wkey, en_def in en_def_fixes.items():
            cur.execute("UPDATE words SET en_definition = ? WHERE word_key = ?", (en_def, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"en_def_fixes failed for {wkey}")
        stats["en_def_fixes"] = len(en_def_fixes)

        # =====================================================================
        # SECTION B: ipa & kk_phonetic fixes
        # =====================================================================
        pron_fixes: dict[str, tuple[str, str]] = {
            "read::v": ("/ˈrid/", "[ˈrid]"),
            "bass::n_adj": ("/ˈbeɪs/", "[ˈbes]"),
            "buffet::n": ("/bəˈfeɪ/", "[bəˈfe]"),
            "sow::v": ("/ˈsoʊ/", "[ˈso]"),
            "wound::n_v": ("/ˈwund/", "[ˈwund]"),
            "lead::v_n": ("/ˈlid/", "[ˈlid]"),
            "learned::adj": ("/ˈlɝnɪd/", "[ˈlɝnɪd]"),
            "wind::n_v": ("/ˈwɪnd/", "[ˈwɪnd]"),
            "live::v_adj": ("/ˈlɪv/", "[ˈlɪv]"),
            "resign::v": ("/rɪˈzaɪn/", "[rɪˈzaɪn]"),
            "attribute::v": ("/əˈtrɪbjut/", "[əˈtrɪbjut]"),
            "combine::v": ("/kəmˈbaɪn/", "[kəmˈbaɪn]"),
            "converse::v": ("/kənˈvɝs/", "[kənˈvɝs]"),
            "convert::v": ("/kənˈvɝt/", "[kənˈvɝt]"),
            "detach::v": ("/dɪˈtætʃ/", "[dɪˈtætʃ]"),
            "construct::v": ("/kənˈstrʌkt/", "[kənˈstrʌkt]"),
            "reject::v": ("/rɪˈdʒɛkt/", "[rɪˈdʒɛkt]"),
            "impress::v": ("/ɪmˈprɛs/", "[ɪmˈprɛs]"),
            "transform::v": ("/trænsˈfɔrm/", "[trænsˈfɔrm]"),
            "conduct::v_n": ("/kənˈdʌkt/", "[kənˈdʌkt]"),
            "console::n_v": ("/kənˈsoʊl/", "[kənˈsol]"),
            "convict::v_n": ("/kənˈvɪkt/", "[kənˈvɪkt]"),
            "adequate::adj": ("/ˈædəkwət/", "[ˈædəkwət]"),
            "appropriate::adj": ("/əˈproʊpriət/", "[əˈpropriət]"),
            "moderate::adj": ("/ˈmɑdərət/", "[ˈmɑdərət]"),
            "museum::n": ("/mjuˈziəm/", "[mjuˈziəm]"),
            "umbrella::n": ("/ʌmˈbrɛlə/", "[ʌmˈbrɛlə]"),
            "effect::n_v": ("/ɪˈfɛkt/", "[ɪˈfɛkt]"),
            "effective::adj": ("/ɪˈfɛktɪv/", "[ɪˈfɛktɪv]"),
            "emerge::v": ("/ɪˈmɝdʒ/", "[ɪˈmɝdʒ]"),
            "emergency::n": ("/ɪˈmɝdʒənsi/", "[ɪˈmɝdʒənsi]"),
            "emotion::n": ("/ɪˈmoʊʃən/", "[ɪˈmoʃən]"),
            "emotional::adj": ("/ɪˈmoʊʃənəl/", "[ɪˈmoʃənəl]"),
            "erupt::v": ("/ɪˈrʌpt/", "[ɪˈrʌpt]"),
            "appendix:numbers::eleven": ("/ɪˈlɛvən/", "[ɪˈlɛvən]"),
            "appendix:numbers::eleventh": ("/ɪˈlɛvənθ/", "[ɪˈlɛvənθ]"),
            "appendix:numbers::twenty-one": ("/ˈtwɛntiˌwʌn/", "[ˈtwɛntiˌwʌn]"),
            "cooperate::v": ("/koʊˈɑpəˌreɪt/", "[koˈɑpəˌret]"),
            "resume::v_n": ("/rɪˈzum/", "[rɪˈzum]"),
        }
        for wkey, (ipa, kk) in pron_fixes.items():
            cur.execute("UPDATE words SET ipa = ?, kk_phonetic = ? WHERE word_key = ?", (ipa, kk, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"pron_fixes failed for {wkey}")
        stats["pron_fixes"] = len(pron_fixes)

        kk_fixed = 0
        for wid, ipa, kk in cur.execute("SELECT id, ipa, kk_phonetic FROM words WHERE kk_phonetic IS NOT NULL").fetchall():
            new_kk = _fix_kk_stress(kk, ipa or "")
            if new_kk != kk:
                cur.execute("UPDATE words SET kk_phonetic = ? WHERE id = ?", (new_kk, wid))
                kk_fixed += 1
        stats["kk_stress_repaired"] = kk_fixed

        # =====================================================================
        # SECTION C: example_en & example_zh fixes
        # =====================================================================
        ex_p0_full: dict[str, tuple[str, str]] = {
            "tune::n_v": (
                "He hummed a cheerful tune while walking home from school.",
                "他放學走路回家時哼著一首輕快的曲調。",
            ),
            "forward::adj_n_v": (
                "Please forward this important email to all club members.",
                "請將這封重要電子郵件轉寄給所有社團成員。",
            ),
            "because::conj": (
                "The school sports day was canceled because it rained heavily.",
                "學校運動會因為下大雨而被取消了。",
            ),
            "muse::n": (
                "The quiet mountain scenery served as a muse for the young poet.",
                "寧靜的山景成了這位年輕詩人的靈感來源。",
            ),
            "shoulder::n": (
                "She carried a heavy backpack over her shoulder on the way to school.",
                "她上學途中肩上背著一個沉重的背包。",
            ),
            "inch::n": (
                "The snow was over three inches deep outside the classroom window.",
                "教室窗外的積雪超過三英寸深。",
            ),
            "medium::adj": (
                "She ordered a medium steak rather than a well-done one.",
                "她點了一客五分熟而不是全熟的牛排。",
            ),
        }
        for wkey, (ex_en, ex_zh) in ex_p0_full.items():
            cur.execute("UPDATE words SET example_en = ?, example_zh = ? WHERE word_key = ?", (ex_en, ex_zh, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"ex_p0_full failed for {wkey}")

        ex_en_only: dict[str, str] = {
            "sea::n": "A lot of plastic waste ends up in the sea and harms marine animals.",
            "o'clock::adv": "Our English class starts at eight o'clock sharp every morning.",
            "otherwise::adv": "You need to finish your project today; otherwise, you will miss the final deadline.",
        }
        for wkey, ex_en in ex_en_only.items():
            cur.execute("UPDATE words SET example_en = ? WHERE word_key = ?", (ex_en, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"ex_en_only failed for {wkey}")

        en_replaces = [
            ("compile::v", "spent hours to compile", "spent hours compiling"),
            ("grumble::v_n", "spending time to grumble", "spending time grumbling"),
            ("observe::v", "spent the afternoon to observe", "spent the afternoon observing"),
            ("vegetarian::n", "choose to be a vegetarian", "choose to be vegetarians"),
        ]
        for wkey, old_s, new_s in en_replaces:
            cur.execute(
                "UPDATE words SET example_en = REPLACE(example_en, ?, ?) WHERE word_key = ?",
                (old_s, new_s, wkey),
            )
            if cur.rowcount != 1:
                raise RuntimeError(f"en_replaces failed for {wkey}")

        zh_replaces = [
            ("crash::n_v", "線上上", "在線上"),
            ("lag::n_v", "線上上", "在線上"),
            ("monitor::n_v", "線上上", "在線上"),
            ("mute::adj_v_n", "線上上課堂討論期間，請將你的麥克風關閉靜音。", "在線上課堂討論期間，請將你的麥克風靜音。"),
            ("virtual::adj", "線上上", "在線上"),
            ("moreover::adv", "擴充套件", "擴充"),
            ("read::v", "擴充套件", "擴充"),
            ("strategic::adj", "擴充套件", "擴張"),
            ("click::v_n", "報名錶", "報名表"),
            ("complete::adj_v", "報名錶", "報名表"),
            ("fill::v_n", "報名錶", "報名表"),
            ("rim::n_v", "溢位", "溢出"),
            ("procedure::n", "安全程式", "安全程序"),
            ("menu::n", "英文選單", "英文菜單"),
            ("waiter::n", "選單上", "菜單上"),
            ("cardinal::n_adj", "意見我們", "意見是我們"),
            ("socialize::v", "社互動動", "社交互動"),
            ("density::n", "高得多的的", "高得多的"),
            ("father::n", "發明的之父", "發明之父"),
            ("item::n", "有趣的的", "有趣的"),
            ("lunar::adj", "最最重要", "最重要"),
            ("merge::v", "在在上個月", "在上個月"),
            ("sober::adj_v", "大家的的", "大家的"),
            ("live::v_adj", "在星期期間", "在平日"),
            ("fin::n", "魚翅", "魚鰭"),
            ("fin::n", "遊動", "游動"),
            ("goose::n", "遊著", "游著"),
            ("pond::n", "遊著", "游著"),
            ("swan::n", "遊過", "游過"),
            ("trout::n", "遊動", "游動"),
            ("mineral::n", "礦物水", "礦泉水"),
            ("frustrate::v", "嚴重挫折進行線上研究的學生", "讓進行線上研究的學生感到嚴重挫敗"),
            ("bridge::n_v", "連線", "連接"),
            ("railroad::n", "連線", "連接"),
            ("span::n_v", "連線", "連接"),
            ("wire::n", "連線", "連接"),
            ("album::n", "儲存", "保存"),
            ("old::adj", "儲存", "保存"),
            ("preservation::n", "儲存", "保存"),
            ("warrant::n", "搜尋令", "搜索票"),
        ]
        for wkey, old_s, new_s in zh_replaces:
            cur.execute(
                "UPDATE words SET example_zh = REPLACE(example_zh, ?, ?) WHERE word_key = ?",
                (old_s, new_s, wkey),
            )
            if cur.rowcount != 1:
                raise RuntimeError(f"zh_replaces failed for {wkey}")

        community_keys = (
            "beautify::v", "bind::v", "civic::adj", "community::n", "couple::n_v",
            "deed::n", "elder::n_adj", "grief::n", "honorable::adj", "member::n",
            "municipal::adj", "neighborhood::n", "priest::n", "public::adj_n",
            "relation::n", "unite::v", "voluntary::adj", "widow::n",
            "worthwhile::adj", "youth::n",
        )
        cp = ",".join("?" for _ in community_keys)
        cur.execute(
            f"UPDATE words SET example_zh = REPLACE(example_zh, '社群', '社區') WHERE word_key IN ({cp})",
            community_keys,
        )
        stats["example_fixes"] = len(ex_p0_full) + len(ex_en_only) + len(en_replaces) + len(zh_replaces) + len(community_keys)

        # =====================================================================
        # SECTION D: Morphemes, word_morphemes, and root_breakdown fixes
        # =====================================================================
        new_roots = [
            ("root:fama", "fam", ["fam"], "名聲、傳言", "fame, report", "Latin",
             "源自拉丁文 fama（傳言、名聲）：fame(名聲)、famous(著名的)。"),
            ("root:fortun", "fortun", ["fortun", "fortune"], "運氣、命運", "chance, luck", "Latin",
             "源自拉丁文 fortuna（運氣、命運）：fortune(財富、運氣)、fortunate(幸運的)、misfortune(不幸)。"),
            ("root:pat", "pat/pass", ["pat", "pass", "passion"], "承受、感受", "suffer, endure, feel", "Latin",
             "拉丁字根 pati 表承受與感受：passion(熱情)、passive(被動的)、patient(耐心的)、compassion(同情)。"),
            ("root:cid_fall", "cad/cas/cid", ["cad", "cas", "cid", "cay", "incide"], "落下、發生", "fall, happen", "Latin",
             "拉丁字根 cadere 表落下與事件發生：accident(意外)、incident(事件)、casual(偶然的)、decay(衰敗)。"),
            ("root:sult_counsel", "sult", ["sult"], "商議、諮詢", "deliberate, take counsel", "Latin",
             "源自拉丁文 consulere（商議）：consult(諮詢)、consultant(顧問)。"),
            ("root:min_project", "min", ["min"], "突出、迫近", "jut out, project", "Latin",
             "源自拉丁文 minere（突出）：prominent(顯著的、突出的)、imminent(迫在眉睫的)。"),
            ("root:tect_build", "tect", ["tect"], "建造、工匠", "builder, carpenter", "Greek",
             "源自希臘文 tekton（工匠、建造者）：architect(建築師)。"),
            ("root:pol_sell", "pol", ["pol"], "販賣、出售", "sell", "Greek",
             "源自希臘文 polein（出售）：monopoly(獨占、壟斷)。"),
            ("root:relig", "relig", ["relig"], "宗教、敬畏", "religion, bind", "Latin",
             "源自拉丁文 religio（宗教、約束）：religion(宗教)、religious(宗教的、虔誠的)。"),
        ]
        for mkey, cf, vars_list, mzh, men, orig, tip in new_roots:
            _upsert_morpheme(
                cur,
                morpheme_key=mkey,
                mtype="root",
                canonical_form=cf,
                variants=vars_list,
                meaning_zh=mzh,
                meaning_en=men,
                origin=orig,
                memory_tip=tip,
            )

        relinks: list[tuple[str, list[tuple[str, int, str, int, int]], str]] = [
            (
                "demonstration::n",
                [("prefix:de-", 0, "de", 0, 2), ("root:monstr", 1, "monstr", 2, 8), ("suffix:-tion", 2, "ation", 8, 13)],
                "de-(加強) + monstr(展示) + -tion/-sion(行為)",
            ),
            ("fame::n", [("root:fama", 0, "fam", 0, 3)], "fam(名聲)"),
            (
                "famous::adj",
                [("root:fama", 0, "fam", 0, 3), ("suffix:-ous", 1, "ous", 3, 6)],
                "fam(名聲) + -ous/-ious(充滿…的)",
            ),
            (
                "content::n_adj",
                [("prefix:con-", 0, "con", 0, 3), ("root:tain", 1, "tent", 3, 7)],
                "con-/com-(共同) + tain/ten/tin(握住、容納)",
            ),
            (
                "content::v_n",
                [("prefix:con-", 0, "con", 0, 3), ("root:tain", 1, "tent", 3, 7)],
                "con-/com-(共同) + tain/ten/tin(握住、容納)",
            ),
            (
                "detention::n",
                [("prefix:de-", 0, "de", 0, 2), ("root:tain", 1, "tent", 2, 6), ("suffix:-tion", 2, "ion", 6, 9)],
                "de-(向下) + tain/ten/tin(握住) + -tion/-sion(行為)",
            ),
            (
                "comply::v",
                [("prefix:con-", 0, "com", 0, 3), ("root:plen", 1, "ply", 3, 6)],
                "con-/com-(完全) + plen/ple(填滿)",
            ),
            (
                "supply::n_v",
                [("prefix:sub-", 0, "sup", 0, 3), ("root:plen", 1, "ply", 3, 6)],
                "sub-(向上) + plen/ple(填滿)",
            ),
            (
                "survey::n_v",
                [("prefix:super-", 0, "sur", 0, 3), ("root:vis", 1, "vey", 3, 6)],
                "super-(在上方) + vid/vis(看)",
            ),
            (
                "religion::n",
                [("root:relig", 0, "relig", 0, 5), ("suffix:-tion", 1, "ion", 5, 8)],
                "relig(宗教、敬畏) + -tion/-sion(行為)",
            ),
            (
                "religious::adj",
                [("root:relig", 0, "relig", 0, 5), ("suffix:-ous", 1, "ious", 5, 9)],
                "relig(宗教、敬畏) + -ous/-ious(充滿…的)",
            ),
            (
                "monopoly::n",
                [("prefix:mono-", 0, "mono", 0, 4), ("root:pol_sell", 1, "pol", 4, 7)],
                "mono-(單一) + pol(販賣)",
            ),
            (
                "architect::n",
                [("root:archi", 0, "archi", 0, 5), ("root:tect_build", 1, "tect", 5, 9)],
                "archi(主要的) + tect(建造)",
            ),
            (
                "foundation::n",
                [("root:fund", 0, "found", 0, 5), ("suffix:-tion", 1, "ation", 5, 10)],
                "fund/found(底子、基礎) + -tion/-sion(行為)",
            ),
            (
                "founder::n",
                [("root:fund", 0, "found", 0, 5), ("suffix:-er", 1, "er", 5, 7)],
                "fund/found(底子、基礎) + -er/-or(做…的人)",
            ),
            (
                "refund::n_v",
                [("prefix:re-", 0, "re", 0, 2), ("root:fus", 1, "fund", 2, 6)],
                "re-(回) + fus/fund(傾倒、流回)",
            ),
            ("fortune::n", [("root:fortun", 0, "fortun", 0, 6)], "fortun(運氣、命運)"),
            (
                "fortunate::adj",
                [("root:fortun", 0, "fortun", 0, 6), ("suffix:-ate", 1, "ate", 6, 9)],
                "fortun(運氣、命運) + -ate(具有…的)",
            ),
            (
                "misfortune::n",
                [("prefix:mis-", 0, "mis", 0, 3), ("root:fortun", 1, "fortune", 3, 10)],
                "mis-(壞、錯誤) + fortun(運氣、命運)",
            ),
            (
                "relief::n",
                [("prefix:re-", 0, "re", 0, 2), ("root:lev", 1, "lief", 2, 6)],
                "re-(再) + lev/lief(舉起、減輕)",
            ),
            (
                "maintenance::n",
                [("root:man", 0, "main", 0, 4), ("root:tain", 1, "ten", 4, 7), ("suffix:-ance", 2, "ance", 7, 11)],
                "man(手) + tain/ten(握住) + -ance/-ence(狀態)",
            ),
            (
                "surround::v",
                [("prefix:super-", 0, "sur", 0, 3), ("root:und", 1, "round", 3, 8)],
                "super-(超越) + und(波浪、淹沒)",
            ),
            (
                "restoration::n",
                [("prefix:re-", 0, "re", 0, 2), ("root:store", 1, "stor", 2, 6), ("suffix:-tion", 2, "ation", 6, 11)],
                "re-(再) + store/staur(建立、修復) + -tion/-sion(行為)",
            ),
            (
                "condition::n_v",
                [("prefix:con-", 0, "con", 0, 3), ("root:dict", 1, "dit", 3, 6), ("suffix:-tion", 2, "ion", 6, 9)],
                "con-/com-(共同) + dict/dit(說、約定) + -tion/-sion(狀態)",
            ),
            (
                "prominent::adj",
                [("prefix:pro-", 0, "pro", 0, 3), ("root:min_project", 1, "min", 3, 6), ("suffix:-ant", 2, "ent", 6, 9)],
                "pro-(向前) + min(突出) + -ant/-ent(形容詞)",
            ),
            (
                "imminent::adj",
                [("prefix:in-", 0, "im", 0, 2), ("root:min_project", 1, "min", 2, 5), ("suffix:-ant", 2, "ent", 5, 8)],
                "in-/im-(向內) + min(突出、迫近) + -ant/-ent(形容詞)",
            ),
            (
                "enterprise::n",
                [("prefix:inter-", 0, "enter", 0, 5), ("root:prehend", 1, "pris", 5, 9)],
                "inter-(在…之間) + prehend/pris(抓住、承擔)",
            ),
            (
                "obligation::n",
                [("prefix:ob-", 0, "ob", 0, 2), ("root:ligare", 1, "lig", 2, 5), ("suffix:-tion", 2, "ation", 5, 10)],
                "ob-(朝向) + ligare(綁、束縛) + -tion/-sion(行為)",
            ),
        ]
        for wkey, spans, rb in relinks:
            _replace_word_morphemes(cur, wkey, spans, rb)

        # Split root:pass -> root:pat
        pat_words = {
            "compassion::n": "con-/com-(共同) + pat/pass(承受、感受) + -tion/-sion(行為)",
            "compatible::adj": "con-/com-(共同) + pat/pass(承受、相容) + -able/-ible(能夠…的)",
            "passion::n": "pat/pass(承受、強烈感受) + -tion/-sion(行為)",
            "passionate::adj": "pat/pass(承受、強烈感受) + -ate(充滿…的)",
            "passive::adj": "pat/pass(承受) + -ive/-ative(具有…傾向的)",
            "patience::n": "pat/pass(承受、忍耐) + -ance/-ence(狀態)",
            "patient::n_adj": "pat/pass(承受、忍耐) + -ant/-ent(呈現…狀態的；執行者)",
        }
        for wkey, rb in pat_words.items():
            _swap_word_morpheme(cur, wkey, "root:pass", "root:pat")
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))

        # Split root:cid -> root:cid_fall
        cid_fall_words = {
            "accident::n": "ad-(朝向) + cad/cas/cid(落下、發生) + -ant/-ent(呈現…狀態的)",
            "casual::adj": "cad/cas/cid(落下、偶然發生) + -al(屬於…的)",
            "coincidence::n": "con-/com-(共同) + cad/cas/cid(落下、發生) + -ance/-ence(狀態)",
            "decay::n_v": "de-(向下) + cad/cas/cid(落下、衰敗)",
            "incident::n": "in-(向內) + cad/cas/cid(落下、發生) + -ant/-ent(呈現…狀態的)",
            "occasion::n": "ob-(朝向) + cad/cas/cid(落下、發生) + -tion/-sion(行為)",
        }
        for wkey, rb in cid_fall_words.items():
            _swap_word_morpheme(cur, wkey, "root:cid", "root:cid_fall")
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))

        # Split root:sult -> root:sult_counsel & fix insult/result root_breakdown
        for wkey, rb in (
            ("consult::v", "con-/com-(共同) + sult(商議)"),
            ("consultant::n", "con-/com-(共同) + sult(商議) + -ant/-ent(人)"),
        ):
            _swap_word_morpheme(cur, wkey, "root:sult", "root:sult_counsel")
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))
        cur.execute("UPDATE words SET root_breakdown = 'in-/im-(向內、向上) + sult(跳躍)' WHERE word_key = 'insult::n_v'")
        cur.execute("UPDATE words SET root_breakdown = 're-(回) + sult(跳躍)' WHERE word_key = 'result::n_v'")

        # Clear false-cognate / incomplete root_breakdowns
        clear_keys = (
            "device::n", "devise::v", "tender::adj", "tactic::n", "disciple::n",
            "formidable::adj", "perform::v", "proportion::n_v", "courteous::adj",
            "sovereign::adj_n", "county::n", "improve::v_n", "complain::v",
            "traitor::n", "comic::adj_n", "gardener::n", "reward::n_v", "refute::v",
            "traffic::n_v", "solemn::adj", "contempt::n", "concert::n", "afford::v",
            "proper::adj", "property::n", "especially::adv", "annoy::v", "control::n_v",
            "supreme::adj", "goodbye::n", "hijack::v_n", "outrage::n_v", "threshold::n",
            "mansion::n", "portion::n_v", "medical::adj", "meditate::v",
            "medication::n", "meditation::n", "curious::adj", "summary::n",
            "spiral::adj_n_v", "accuracy::n", "accurate::adj", "escape::v_n",
            "escort::n_v", "excerpt::n_v", "permanent::adj", "interval::n",
            "persevere::v", "remedy::n_v", "secure::v_adj", "unprecedented::adj",
        )
        cp2 = ",".join("?" for _ in clear_keys)
        cur.execute(
            f"DELETE FROM word_morphemes WHERE word_id IN (SELECT id FROM words WHERE word_key IN ({cp2}))",
            clear_keys,
        )
        cur.execute(
            f"UPDATE words SET root_breakdown = NULL WHERE word_key IN ({cp2})",
            clear_keys,
        )

        # Direct root_breakdown text fixes
        rb_text_fixes = {
            "husband::n": "hus(家、房屋) + band(居住者、主)",
            "inning::n": "in(在內) + -ing(名詞尾)",
            "nowadays::adv": "now(現在) + a(在…中) + days(日子)",
            "superficial::adj": "super-(超越) + fici(表面) + -al(屬於…的)",
            "resort::n_v": "re-(再) + sort(出去、訴諸)",
            "excel::v": "ex-(向外) + cel(高聳、超越)",
        }
        for wkey, rb in rb_text_fixes.items():
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))

        # Fix 22 in-/im-(不) -> in-/im-(向內)
        inward_keys = (
            "implication::n", "implicit::adj", "imposing::adj", "impressive::adj",
            "inclusive::adj", "indigenous::adj", "indulge::v", "infectious::adj",
            "inform::v", "ingredient::n", "inherent::adj", "innovative::adj",
            "instance::n", "instant::adj_n", "instruction::n", "insurance::n",
            "intent::n_adj", "intention::n", "intonation::n", "intuition::n",
            "invasion::n", "invention::n",
        )
        ip = ",".join("?" for _ in inward_keys)
        cur.execute(
            f"UPDATE words SET root_breakdown = REPLACE(root_breakdown, 'in-/im-(不)', 'in-/im-(向內)') WHERE word_key IN ({ip})",
            inward_keys,
        )
        stats["inward_prefix_fixed"] = cur.rowcount

        # Update morpheme metadata
        morph_meta = {
            "root:pass": {"meaning_zh": "步、通過", "memory_tip": "拉丁字根 passus 表腳步、通過：passage(通道)、surpass(超越)、underpass(地下道)、compass(羅盤)。"},
            "root:cid": {"meaning_zh": "切、決定", "memory_tip": "拉丁字根 caedere 表切割、決斷：decide(決定)、decision(決定)、precise(精確的)、concise(簡潔的)。"},
            "root:sult": {"meaning_zh": "跳躍", "memory_tip": "拉丁字根 salire 表跳躍：insult(跳到別人頭上→侮辱)、result(跳回來的結果)。"},
            "root:cel": {"meaning_zh": "高聳、超越", "origin": "Latin", "memory_tip": "拉丁字根 cellere 表高聳、超越：excel(勝過、擅長)、excellent(優秀的)。"},
            "root:cert": {"meaning_zh": "確定、證實", "origin": "Latin", "memory_tip": "拉丁字根 certus 表確定無疑：certain(確定的)、certainty(確定性)、certificate(證書)、certify(證明)。"},
            "root:tempt": {"meaning_zh": "嘗試、考驗", "origin": "Latin", "memory_tip": "拉丁字根 temptare 表嘗試與試探：attempt(嘗試)、tempt(誘惑)、temptation(誘惑)。"},
            "root:cap": {"meaning_zh": "抓取、容納", "memory_tip": "用手抓住或容納：capture(捕獲)、capable(有能力的)、capacity(容量)、accept(接受)、concept(概念)。"},
            "root:tend": {"memory_tip": "拉丁字根 tendere 表伸展、趨向：extend(延伸)、attend(出席、專心)、intend(打算)、pretend(假裝)、tension(緊張)。"},
            "root:plic": {"memory_tip": "層層展開：apply、reply、imply、multiply、complicate、complex、explicit。"},
            "root:tact": {"memory_tip": "觸摸或實際接觸：contact(接觸、聯絡)、intact(完整無缺的)、contagious(傳染性的)。"},
            "root:form": {"memory_tip": "形態與塑造：form、formal、format、inform、reform、transform、uniform。"},
            "root:fam": {"meaning_zh": "家庭、家屬", "origin": "Latin", "memory_tip": "源自拉丁文 familia（家庭、家族）：family(家庭)、familiar(熟悉的)。"},
            "root:gard": {"origin": "Germanic", "memory_tip": "表看守、注意：guard(守衛)、regard(注視、看待)、regardless(不顧)。"},
            "root:ward": {"origin": "Old English", "memory_tip": "古英語表朝向某方向：forward(向前)、backward(向後)、upward(向上)、toward(朝向)。"},
            "root:lief": {"origin": "Old English", "memory_tip": "古英語表信任與信念：belief(信仰)、believe(相信)。"},
            "root:main": {"origin": "Latin", "memory_tip": "源自拉丁文 manere（停留、保持）：remain(保持、留下)、permanent(永久的)。"},
            "root:pros": {"origin": "Latin", "memory_tip": "源自拉丁文 prosa oratio（直白平鋪的演說）：prose(散文)。"},
            "root:lum": {"memory_tip": "照亮與光明：illuminate(照亮)、luminous(發光的)、translucent(半透明的)。"},
            "root:liber": {"memory_tip": "拉丁字根 liber 表自由：liberal(自由的、開明的)、liberate(解放)、liberty(自由)。"},
            "root:iron": {"origin": "Greek", "memory_tip": "源自希臘文 eironeia（假裝無知、反語）：irony(諷刺)、ironic(諷刺的)。"},
            "root:tail": {"origin": "Old French", "memory_tip": "源自法文 tailler（裁剪、切分）：tailor(裁縫師)、detail(細節)、retail(零售)。"},
            "root:crimin": {"meaning_zh": "分辨、控訴、罪行", "origin": "Latin", "memory_tip": "拉丁字根 crimen 原指判斷與控訴：criminal(罪犯)、discriminate(區分、歧視)。"},
        }
        for mkey, fields in morph_meta.items():
            set_clause = ", ".join(f"{k} = ?" for k in fields)
            cur.execute(
                f"UPDATE morphemes SET {set_clause} WHERE morpheme_key = ?",
                (*fields.values(), mkey),
            )

        oe_roots = (
            "root:short", "root:back", "root:broad", "root:child", "root:down", "root:hand",
            "root:hard", "root:health", "root:lead", "root:length", "root:light", "root:like",
            "root:long", "root:love", "root:low", "root:mind", "root:out", "root:ris",
            "root:shame", "root:side", "root:sneak", "root:wake", "root:way", "root:work",
            "root:after", "root:belief", "root:fast", "root:fear", "root:flow", "root:fool",
            "root:fresh", "root:fright", "root:hind", "root:lie", "root:neath", "root:new",
            "root:sleep", "root:take", "root:understand", "root:wak", "root:war", "root:ware",
            "root:weak", "root:whelm", "root:wide", "root:wise", "root:wit", "root:wonder",
            "root:wood", "root:worth", "root:yond", "root:youth",
        )
        op = ",".join("?" for _ in oe_roots)
        cur.execute(f"UPDATE morphemes SET origin = 'Old English' WHERE morpheme_key IN ({op})", oe_roots)
        stats["oe_origins_fixed"] = cur.rowcount

        # Merge duplicate roots
        merge_pairs = [
            ("root:publ", "root:public"),
            ("root:ple", "root:plen"),
            ("root:radi", "root:rad"),
            ("root:mani", "root:man"),
            ("root:pete", "root:pet"),
            ("root:petit", "root:pet"),
            ("root:plaudere", "root:plaud"),
            ("root:fens", "root:fend"),
            ("root:haer", "root:here"),
            ("root:wak", "root:wake"),
            ("root:war", "root:ware"),
            ("root:warant", "root:warrant"),
            ("root:nym", "root:onym"),
            ("root:dem", "root:demo"),
            ("root:civ", "root:civil"),
            ("root:judic", "root:jud"),
            ("root:nation", "root:nat"),
            ("root:mis", "root:mit"),
            ("root:gred", "root:grad"),
            ("root:gree", "root:grad"),
            ("root:stroy", "root:struct"),
            ("root:stingu", "root:stinct"),
            ("root:serere", "root:sert"),
            ("root:liev", "root:lev"),
            ("root:volt", "root:volv"),
            ("root:aev", "root:etern"),
            ("root:alius", "root:alien"),
            ("root:caus", "root:cus"),
            ("root:clar", "root:clear"),
        ]
        merged = 0
        for old_k, target_k in merge_pairs:
            merged += _merge_morpheme(cur, old_k, target_k)
        stats["merged_duplicate_roots"] = merged

        # Recalculate word_count & prune orphans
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
        cur.execute("DELETE FROM morphemes WHERE word_count = 0")
        stats["pruned_orphan_morphemes"] = cur.rowcount

        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()

    return stats


if __name__ == "__main__":
    print(json.dumps(apply_fixes(), ensure_ascii=False, indent=2))
