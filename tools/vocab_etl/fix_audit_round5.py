"""Apply Round 5 P0+P1 morpheme, word_morphemes, and root_breakdown fixes."""
from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"


def _get_morpheme_id(cur: sqlite3.Cursor, morpheme_key: str) -> int:
    row = cur.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (morpheme_key,)).fetchone()
    if not row:
        raise RuntimeError(f"Expected morpheme_key not found: {morpheme_key}")
    return row[0]


def _replace_word_morphemes(
    cur: sqlite3.Cursor,
    word_key: str,
    spans: list[tuple[str, int, str, int, int]],
    root_breakdown: str | None = None,
) -> None:
    row = cur.execute("SELECT id, word FROM words WHERE word_key = ?", (word_key,)).fetchone()
    if not row:
        raise RuntimeError(f"Expected word_key not found: {word_key}")
    word_id, word_text = row
    cur.execute("DELETE FROM word_morphemes WHERE word_id = ?", (word_id,))
    prev_end = 0
    for mkey, order_idx, matched_surface, start, end in spans:
        if start < prev_end:
            raise RuntimeError(f"Overlapping span for {word_key}: {start} < {prev_end}")
        prev_end = end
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
    if root_breakdown is not None:
        cur.execute("UPDATE words SET root_breakdown = ? WHERE id = ?", (root_breakdown, word_id))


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


def apply_fixes(db_path: Path = DB_PATH) -> dict[str, int]:
    conn = sqlite3.connect(str(db_path))
    cur = conn.cursor()
    stats: dict[str, int] = {}

    try:
        # =====================================================================
        # A. P0 Re-links, memory_tip, meaning_en, and root_breakdown fixes
        # =====================================================================
        _replace_word_morphemes(
            cur,
            "attain::v_n",
            [("prefix:ad-", 0, "at", 0, 2), ("root:tact", 1, "tain", 2, 6)],
            "ad-(朝向) + tact/tang/tag(觸及、達到)",
        )
        _replace_word_morphemes(
            cur,
            "convey::v",
            [("prefix:con-", 0, "con", 0, 3), ("root:vi", 1, "vey", 3, 6)],
            "con-/com-(共同) + vi/via/vey(道路、運送)",
        )

        # Remove bogus suffix:-ize link on paralyze::v if present
        cur.execute(
            """
            DELETE FROM word_morphemes
            WHERE word_id = (SELECT id FROM words WHERE word_key = 'paralyze::v')
              AND morpheme_id = (SELECT id FROM morphemes WHERE morpheme_key = 'suffix:-ize')
            """
        )

        morph_meta = {
            "root:sol": {"memory_tip": "拉丁字根 solus 表單獨、唯一：solo(獨奏)、solitary(孤獨的)、desolate(荒涼的)。"},
            "root:lev": {"memory_tip": "拉丁字根 levis 表輕、舉起：elevate(舉起、提升)、elevator(電梯)、relieve(減輕)、relief(緩解)。"},
            "root:min": {"memory_tip": "拉丁字根 minor 表小、少：minor(次要的)、minority(少數)、diminish(減少)、minimum(最小值)。"},
            "prefix:circum-": {"memory_tip": "繞一圈、周圍：circumstance(環境、情況)、circumference(圓周)、circumvent(規避)。"},
            "root:sing": {
                "origin": "Latin",
                "memory_tip": "源自拉丁文 singulus（單一、個別）：single(單一的)、singular(單數的、非凡的)。",
            },
            "root:cid": {"meaning_en": "cut, decide"},
            "root:leg": {"meaning_en": "choose, gather, read"},
            "root:pass": {"meaning_en": "step, pass"},
            "root:cap": {"meaning_en": "take, seize, hold"},
            "root:tech": {"memory_tip": "希臘字根 tekhne 表技藝、工藝：technology(科技)、technical(技術的)、technique(技巧)。"},
            "root:nomin": {"memory_tip": "拉丁字根 nomen 表名字：nominate(提名)、nomination(提名)、nominal(名義上的)。"},
            "suffix:-ary": {"memory_tip": "表場所、人或相關事物／形容詞：library(圖書館)、secretary(秘書)、voluntary(自願的)、temporary(暫時的)。"},
        }
        for mkey, fields in morph_meta.items():
            set_clause = ", ".join(f"{k} = ?" for k in fields)
            cur.execute(
                f"UPDATE morphemes SET {set_clause} WHERE morpheme_key = ?",
                (*fields.values(), mkey),
            )
        stats["morpheme_meta_updated"] = len(morph_meta)

        rb_exact: dict[str, str] = {
            # P0 stale drift, folk etymologies, serv(保存), duplicate affixes
            "harmful::adj": "harm(傷害) + -ful(充滿…的)",
            "restore::v": "re-(再、回) + store/staur(建立、修復)",
            "exert::v": "ex-(向外) + sert(伸出、連接)",
            "gospel::n": "good(好) + spell(消息、話語)",
            "rescue::n_v": "re-(回、離開) + ex-(向外) + quat(搖動、驅離)",
            "carnival::n": "carn(肉) + lev(移除、減輕)",
            "temper::n": "temper(調和、節制)",
            "country::n": "contr(對面、相對) + -y(場所、領域)",
            "stomach::n": "stomach(喉嚨、胃)",
            "engine::n": "in-(向內) + gen(產生)",
            "profile::n_v": "pro-(向前) + fil(線、輪廓)",
            "unless::conj": "on(在…條件下) + less(較少)",
            "conserve::v_n": "con-/com-(完全) + serv(保存)",
            "conservative::adj_n": "con-/com-(共同) + serv(保存) + -ive/-ative(具有…傾向的)",
            "observe::v": "ob-(朝向) + serv(保持、注視)",
            "preserve::v": "pre-(在…之前) + serv(保存)",
            "preservation::n": "pre-(在…之前) + serv(保存) + -tion/-sion(行為)",
            "reserve::n_v": "re-(向後、留) + serv(保存)",
            "reservoir::n": "re-(向後、留) + serv(保存)",
            "communicate::v": "commun(共同、交流) + -ate(使…)",
            "communication::n": "commun(共同、交流) + -tion/-sion(行為)",
            "paralyze::v": "para-(旁邊) + lyze(解開、鬆脫)",
            "redundancy::n": "re-(回、溢出) + und/abound(波浪) + -ancy/-ency(狀態)",
            # P1 OE a- words
            "aloud::adv": "a-(在…狀態) + loud(大聲的)",
            "arise::v": "a-(向上、起來) + rise(升起)",
            "arouse::v": "a-(向上、使…) + rouse(喚醒)",
            "ashamed::adj": "a-(完全、感到…) + shame(羞恥)",
            # P1 wrong prefix/root glosses
            "overtake::v": "over(越過、追及) + take(拿、抓)",
            "behalf::n": "be(在…旁、為了) + half(一方)",
            "within::prep_adv": "with(朝向、在…) + in(在內)",
            "without::prep_adv": "with(相對、遠離) + out(在外)",
            # P1 dropped core prefixes/roots
            "dispensable::adj": "dis-(分開、免除) + pend/pens(秤重、分配) + -able/-ible(能夠…的)",
            "emergency::n": "e-(向外) + merg(浸沒) + -ency(狀態)",
            "directory::n": "di-(分開) + rect/reg(引導) + -ary/-ory(相關事物)",
            "evoke::v": "e-(向外) + voke(喊叫)",
            "avert::v": "a-/ab-(離開) + vert/vers(轉向)",
            "erect::v_adj": "e-(向外、向上) + rect(直立、筆直)",
            "cathedral::n": "cata-(向下) + hedra(座位) + -al(屬於…的)",
            "definitive::adj": "de-(完全、劃出) + fin(界線) + -ive/-ative(具有…傾向的)",
            "description::n": "de-(向下、描繪) + scrib/script(寫) + -tion/-sion(行為)",
            "respective::adj": "re-(回、各自) + spec/spect/spic(看) + -ive/-ative(具有…傾向的)",
            "indifferent::adj": "in-/im-(不) + dis-(分開) + fer(攜帶) + -ant/-ent(呈現…狀態的)",
            "medieval::adj": "med/mid(中間) + aev(時代) + -al(屬於…的)",
        }
        for wkey, rb in rb_exact.items():
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"rb_exact failed for {wkey}")

        # P1 dis-(不) -> dis-(分開)
        for wkey in ("dispose::v", "disposal::n", "disposable::adj_n", "district::n", "differ::v", "differentiate::v", "dispute::n_v"):
            cur.execute(
                "UPDATE words SET root_breakdown = REPLACE(root_breakdown, 'dis-(不)', 'dis-(分開)') WHERE word_key = ?",
                (wkey,),
            )
        cur.execute(
            "UPDATE words SET root_breakdown = REPLACE(root_breakdown, '-al(屬於…的)', '-al(行為)') WHERE word_key = 'disposal::n'"
        )

        # P1 ob-, de-, re-, root/suffix gloss replacements
        rb_replaces: list[tuple[str, str, str]] = [
            ("obscure::adj_v", "ob-(對抗)", "ob-(完全、覆蓋)"),
            ("obtain::v", "ob-(相對)", "ob-(朝向、取得)"),
            ("depart::v", "de-(向下)", "de-(離開、分開)"),
            ("deprive::v", "de-(向下)", "de-(除去、完全)"),
            ("deplete::v", "de-(向下)", "de-(除去、相反)"),
            ("desert::n_v", "de-(向下)", "de-(解除、離開)"),
            ("defend::v", "de-(向下)", "de-(離開、擋開)"),
            ("defense::n", "de-(向下)", "de-(離開、擋開)"),
            ("deduct::v", "de-(向下)", "de-(除去、減去)"),
            ("derive::v", "de-(向下)", "de-(從…引出)"),
            ("defeat::n_v", "de-(向下)", "de-(除去、相反)"),
            ("defect::n_v", "de-(向下)", "de-(離開、缺少)"),
            ("deficit::n", "de-(向下)", "de-(離開、缺少)"),
            ("decide::v", "de-(向下)", "de-(切斷、除去)"),
            ("define::v", "de-(向下)", "de-(完全、劃出)"),
            ("define::v", "fin(結束)", "fin(界線)"),
            ("determine::v", "de-(向下)", "de-(完全、劃出)"),
            ("deliberate::adj_v", "de-(向下)", "de-(完全)"),
            ("demand::n_v", "de-(向下)", "de-(完全、加強)"),
            ("deserve::v", "de-(向下)", "de-(完全)"),
            ("devote::v", "de-(向下)", "de-(完全)"),
            ("clarify::v", "clear(清除)", "clear(清楚的、明亮的)"),
            ("clarity::n", "clear(清除)", "clear(清楚的、明亮的)"),
            ("oriental::adj_n", "orient(定向)", "orient(東方、升起)"),
            ("habitual::adj", "habit(居住)", "habit(習慣)"),
            ("hospitalize::v", "hospital(招待)", "hospital(醫院)"),
            ("lecture::n_v", "leg(選擇)", "leg/lect(閱讀、講讀)"),
            ("lecturer::n", "leg(選擇)", "leg/lect(閱讀、講讀)"),
            ("democratic::adj", "crat(擁護者)", "crat(統治、權力)"),
            ("resign::v", "re-(再) + sign(記號)", "re-(反、取消) + sign(簽署)"),
            ("reveal::v", "re-(再)", "re-(反、拉開)"),
            ("remote::adj", "re-(再)", "re-(向後、遠離)"),
            ("remove::v", "re-(再)", "re-(向後、離開)"),
            ("laundry::n", "-y(充滿…的)", "-y(場所、事物)"),
        ]
        for wkey, old_s, new_s in rb_replaces:
            cur.execute(
                "UPDATE words SET root_breakdown = REPLACE(root_breakdown, ?, ?) WHERE word_key = ?",
                (old_s, new_s, wkey),
            )

        re_groups = {
            "re-(反、回)": ("rebel::n_v", "refuse::v", "reluctant::adj", "retort::n_v", "reverse::v_adj_n", "revolt::n_v"),
            "re-(反、對抗)": ("resist::v", "resistant::adj"),
            "re-(向後)": ("recession::n", "retire::v_n", "retreat::n_v"),
            "re-(向後、回)": (
                "reduce::v", "reduction::n", "reflect::v", "reflection::n", "reflective::adj",
                "refuge::n", "refugee::n", "reject::v", "rejection::n",
                "restrain::v", "restrict::v", "restriction::n",
            ),
            "re-(向後、留)": ("remain::v", "retain::v"),
            "re-(回)": ("repay::v", "reply::n_v", "respond::v", "response::n", "return::v_n"),
        }
        for new_re, keys in re_groups.items():
            kp = ",".join("?" for _ in keys)
            cur.execute(
                f"UPDATE words SET root_breakdown = REPLACE(root_breakdown, 're-(再)', ?) WHERE word_key IN ({kp})",
                (new_re, *keys),
            )

        for wkey in ("accessory::n_adj", "commentary::n", "inventory::n_v", "dictionary::n"):
            cur.execute(
                "UPDATE words SET root_breakdown = REPLACE(root_breakdown, '-ary/-ory(場所)', '-ary/-ory(相關事物)') WHERE word_key = ?",
                (wkey,),
            )
        for wkey in ("cowardly::adj", "elderly::adj", "lively::adj", "lonely::adj", "lovely::adj"):
            cur.execute(
                "UPDATE words SET root_breakdown = REPLACE(root_breakdown, '-ly(以…方式)', '-ly(像…的、具有…性質的)') WHERE word_key = ?",
                (wkey,),
            )
        stats["root_breakdown_fixes"] = len(rb_exact) + len(rb_replaces) + 45

        # =====================================================================
        # C. P1 word_morphemes span fixes & duplicate root merges
        # =====================================================================
        span_relinks: list[tuple[str, list[tuple[str, int, str, int, int]], str | None]] = [
            ("adore::v", [("prefix:ad-", 0, "ad", 0, 2), ("root:orare", 1, "ore", 2, 5)], None),
            ("communicate::v", [("root:commun", 0, "commun", 0, 6), ("suffix:-ate", 1, "ate", 8, 11)], None),
            ("communication::n", [("root:commun", 0, "commun", 0, 6), ("suffix:-tion", 1, "ation", 8, 13)], None),
            ("telecommunications::n", [("prefix:tele-", 0, "tele", 0, 4), ("root:commun", 1, "commun", 4, 10), ("suffix:-tion", 2, "tion", 13, 17)], None),
            ("abundance::n", [("prefix:ab-", 0, "ab", 0, 2), ("root:und", 1, "und", 2, 5), ("suffix:-ance", 2, "ance", 5, 9)], "ab-(離開、溢出) + und/abound(波浪) + -ance/-ence(狀態)"),
            ("agricultural::adj", [("root:agri", 0, "agri", 0, 4), ("root:cult", 1, "cult", 4, 8), ("suffix:-ure", 2, "ur", 8, 10), ("suffix:-al", 3, "al", 10, 12)], None),
            ("substance::n", [("prefix:sub-", 0, "sub", 0, 3), ("root:stat", 1, "st", 3, 5), ("suffix:-ance", 2, "ance", 5, 9)], None),
            ("awful::adj", [("root:awe", 0, "aw", 0, 2), ("suffix:-ful", 1, "ful", 2, 5)], None),
            ("glamorous::adj", [("root:glamour", 0, "glamor", 0, 6), ("suffix:-ous", 1, "ous", 6, 9)], None),
            ("stylish::adj", [("root:style", 0, "styl", 0, 4), ("suffix:-ish", 1, "ish", 4, 7)], None),
            ("literate::adj_n", [("root:litera", 0, "liter", 0, 5), ("suffix:-ate", 1, "ate", 5, 8)], None),
            ("communicative::adj", [("root:commun", 0, "commun", 0, 6), ("suffix:-ive", 1, "ive", 10, 13)], None),
            ("intensive::adj", [("root:intense", 0, "intens", 0, 6), ("suffix:-ive", 1, "ive", 6, 9)], None),
            ("legislative::adj", [("suffix:-ive", 0, "ive", 8, 11)], None),
            # 5 -ment words
            ("garment::n", [("root:garn", 0, "gar", 0, 3), ("suffix:-ment", 1, "ment", 3, 7)], None),
            ("implement::v_n", [("prefix:in-", 0, "im", 0, 2), ("root:plen", 1, "ple", 2, 5), ("suffix:-ment", 2, "ment", 5, 9)], None),
            ("instrument::n", [("prefix:in-", 0, "in", 0, 2), ("root:struct", 1, "stru", 2, 6), ("suffix:-ment", 2, "ment", 6, 10)], "in-/im-(向內) + struct(建造、構造) + -ment(名詞：工具)"),
            ("judgment::n", [("root:judge", 0, "judg", 0, 4), ("suffix:-ment", 1, "ment", 4, 8)], None),
            ("moment::n", [("root:mov", 0, "mo", 0, 2), ("suffix:-ment", 1, "ment", 2, 6)], None),
            # 8 -y words
            ("dusty::adj", [("root:dust", 0, "dust", 0, 4), ("suffix:-y", 1, "y", 4, 5)], None),
            ("hasty::adj", [("root:haste", 0, "hast", 0, 4), ("suffix:-y", 1, "y", 4, 5)], None),
            ("lofty::adj", [("root:loft", 0, "loft", 0, 4), ("suffix:-y", 1, "y", 4, 5)], None),
            ("naughty::adj", [("root:naught", 0, "naught", 0, 6), ("suffix:-y", 1, "y", 6, 7)], None),
            ("tasty::adj", [("root:taste", 0, "tast", 0, 4), ("suffix:-y", 1, "y", 4, 5)], None),
            ("witty::adj", [("root:wit", 0, "wit", 0, 3), ("suffix:-y", 1, "y", 4, 5)], None),
            ("sunny::adj", [("root:sun", 0, "sun", 0, 3), ("suffix:-y", 1, "y", 4, 5)], None),
            ("sloppy::adj", [("root:slop", 0, "slop", 0, 4), ("suffix:-y", 1, "y", 5, 6)], None),
            # 14 -ation words
            ("calculation::n", [("root:calcul", 0, "calcul", 0, 6), ("suffix:-tion", 1, "ation", 6, 11)], None),
            ("celebration::n", [("root:celebr", 0, "celebr", 0, 6), ("suffix:-tion", 1, "ation", 6, 11)], None),
            ("circulation::n", [("root:circ", 0, "circul", 0, 6), ("suffix:-tion", 1, "ation", 6, 11)], None),
            ("collaboration::n", [("prefix:con-", 0, "col", 0, 3), ("root:labor", 1, "labor", 3, 8), ("suffix:-tion", 2, "ation", 8, 13)], None),
            ("confederation::n", [("prefix:con-", 0, "con", 0, 3), ("root:feder", 1, "feder", 3, 8), ("suffix:-tion", 2, "ation", 8, 13)], None),
            ("corporation::n", [("root:corp", 0, "corpor", 0, 6), ("suffix:-tion", 1, "ation", 6, 11)], None),
            ("equation::n", [("root:equ", 0, "equ", 0, 3), ("suffix:-tion", 1, "ation", 3, 8)], None),
            ("hesitation::n", [("root:hesit", 0, "hesit", 0, 5), ("suffix:-tion", 1, "ation", 5, 10)], None),
            ("legislation::n", [("suffix:-tion", 0, "ation", 6, 11)], None),
            ("liberation::n", [("root:liber", 0, "liber", 0, 5), ("suffix:-tion", 1, "ation", 5, 10)], None),
            ("negotiation::n", [("root:negoti", 0, "negoti", 0, 6), ("suffix:-tion", 1, "ation", 6, 11)], None),
            ("participation::n", [("root:part", 0, "part", 0, 4), ("suffix:-tion", 1, "ation", 8, 13)], None),
            ("population::n", [("root:pop", 0, "popul", 0, 5), ("suffix:-tion", 1, "ation", 5, 10)], None),
            ("radiation::n", [("root:rad", 0, "rad", 0, 3), ("suffix:-tion", 1, "ation", 4, 9)], None),
        ]
        for wkey, spans, rb in span_relinks:
            _replace_word_morphemes(cur, wkey, spans, rb)
        stats["span_relinks"] = len(span_relinks)

        # Merge duplicate roots
        merge_pairs = [
            ("root:cracy", "root:crat"),
            ("root:minim", "root:min"),
            ("root:ploy", "root:plic"),
            ("root:gnor", "root:gn"),
            ("root:ignor", "root:gn"),
            ("root:comput", "root:count"),
            ("root:computer", "root:count"),
        ]
        merged = 0
        for old_k, target_k in merge_pairs:
            merged += _merge_morpheme(cur, old_k, target_k)
        cur.execute(
            "UPDATE morphemes SET canonical_form = 'crat/cracy', variants_json = '[\"crat\",\"cracy\"]' WHERE morpheme_key = 'root:crat'"
        )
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
