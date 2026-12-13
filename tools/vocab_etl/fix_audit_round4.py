"""Apply Round 4 final polish fixes: 27 Chinese fixes + Pass 2 morpheme & etymology fixes."""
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


def apply_fixes(db_path: Path = DB_PATH) -> dict[str, int]:
    conn = sqlite3.connect(str(db_path))
    cur = conn.cursor()
    stats: dict[str, int] = {}

    try:
        # =====================================================================
        # SECTION A: Final 27 Chinese fixes
        # =====================================================================
        zh_meaning_replaces = [
            ("expand::v", "擴充套件", "擴展"),
            ("refrigerator::n", "電電冰箱", "電冰箱"),
            ("cocoa::n", "可卡", "可可"),
            ("forbid::v", "不準", "不准"),
            ("paddle::n_v", "劃槳", "划槳"),
            ("keep::v_n", "儲存", "保存"),
            ("preservation::n", "儲存", "保存"),
            ("preserve::v", "儲存", "保存"),
            ("facility::n", "裝置", "設備"),
            ("scoop::n_v", "報道", "報導"),
            ("console::n_v", "儀錶板", "儀表板"),
            ("panel::n", "儀錶板", "儀表板"),
        ]
        for wkey, old_s, new_s in zh_meaning_replaces:
            cur.execute(
                "UPDATE words SET zh_meaning = REPLACE(zh_meaning, ?, ?) WHERE word_key = ?",
                (old_s, new_s, wkey),
            )
            if cur.rowcount != 1:
                raise RuntimeError(f"zh_meaning replace failed for {wkey}")

        zh_exact = {
            "capability::n": "[n.] 能力，才能，性能",
            "conservation::n": "[n.] 保存，保育，保護",
            "conserve::v_n": "[v.] 保存，保護，節省；[n.] 果醬，蜜餞",
        }
        for wkey, val in zh_exact.items():
            cur.execute("UPDATE words SET zh_meaning = ? WHERE word_key = ?", (val, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"zh_exact failed for {wkey}")

        ex_zh_replaces = [
            ("opponent::n", "對手錶現", "對手表現"),
            ("tribute::n", "歌手錶達", "歌手表達"),
            ("ingredient::n", "義大利義大利麵醬", "義大利麵醬"),
            ("attic::n", "儲存", "保存"),
            ("cabinet::n", "裝置", "設備"),
            ("crew::n", "裝置", "設備"),
            ("modernize::v", "裝置", "設備"),
            ("operate::v", "裝置", "設備"),
            ("ready::adj_v", "裝置", "設備"),
            ("storage::n", "裝置", "設備"),
            ("directive::n", "規定 的新指令", "規定的新指令"),
            ("hesitation::n", "獎學金的offer", "獎學金的邀約"),
            ("enter::v", "訪問", "存取"),
        ]
        for wkey, old_s, new_s in ex_zh_replaces:
            cur.execute(
                "UPDATE words SET example_zh = REPLACE(example_zh, ?, ?) WHERE word_key = ?",
                (old_s, new_s, wkey),
            )
            if cur.rowcount != 1:
                raise RuntimeError(f"example_zh replace failed for {wkey}")
        stats["chinese_fixes"] = len(zh_meaning_replaces) + len(zh_exact) + len(ex_zh_replaces)

        # =====================================================================
        # SECTION B: Pass 2 Morphemes, word_morphemes, and root_breakdown fixes
        # =====================================================================
        new_roots = [
            ("root:leg_law", "leg/legis", ["leg", "legis", "leag"], "法律、委派", "law, appoint", "Latin",
             "源自拉丁文 lex/legis（法律、委派）：legal(合法的)、colleague(同事)、delegate(代表)。"),
            ("root:host_enemy", "host", ["host"], "敵人、敵意", "enemy", "Latin",
             "源自拉丁文 hostis（敵人）：hostile(敵對的)、hostility(敵意)。"),
            ("root:mass_lump", "mass", ["mass"], "團塊、大量", "lump, bulk", "Latin",
             "源自拉丁文 massa（團塊、大量）：mass(大量)、massive(巨大的)。"),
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
            # Dissolve root:dist
            (
                "distance::n",
                [("prefix:dis-", 0, "di", 0, 2), ("root:stat", 1, "sta", 2, 5), ("suffix:-ance", 2, "nce", 5, 8)],
                "dis-(分開) + stat/sta(站立) + -ance/-ence(狀態)",
            ),
            (
                "distant::adj",
                [("prefix:dis-", 0, "di", 0, 2), ("root:stat", 1, "sta", 2, 5), ("suffix:-ant", 2, "nt", 5, 7)],
                "dis-(分開) + stat/sta(站立) + -ant/-ent(…的)",
            ),
            (
                "distinction::n",
                [("prefix:dis-", 0, "di", 0, 2), ("root:stinct", 1, "stinct", 2, 8), ("suffix:-tion", 2, "ion", 8, 11)],
                "dis-(分開) + stinct(標記、區分) + -tion/-sion(行為)",
            ),
            (
                "distinctive::adj",
                [("prefix:dis-", 0, "di", 0, 2), ("root:stinct", 1, "stinct", 2, 8), ("suffix:-ive", 2, "ive", 8, 11)],
                "dis-(分開) + stinct(標記、區分) + -ive/-ative(…的)",
            ),
            (
                "distinguished::adj",
                [("prefix:dis-", 0, "di", 0, 2), ("root:stinct", 1, "stingu", 2, 8)],
                "dis-(分開) + stinct/stingu(標記、區分)",
            ),
            (
                "distribution::n",
                [("prefix:dis-", 0, "dis", 0, 3), ("root:tribut", 1, "tribut", 3, 9), ("suffix:-tion", 2, "ion", 9, 12)],
                "dis-(分開) + tribut(給予、分配) + -tion/-sion(行為)",
            ),
            (
                "disturbance::n",
                [("prefix:dis-", 0, "dis", 0, 3), ("root:turb", 1, "turb", 3, 7), ("suffix:-ance", 2, "ance", 7, 11)],
                "dis-(徹底) + turb(擾亂) + -ance/-ence(狀態)",
            ),
            # Fix root:inter false absorptions
            (
                "interpretation::n",
                [("prefix:inter-", 0, "inter", 0, 5), ("root:prec", 1, "pret", 5, 9), ("suffix:-tion", 2, "ation", 9, 14)],
                "inter-(在…之間) + prec/pret(評價、解釋) + -tion/-sion(行為)",
            ),
            (
                "interpreter::n",
                [("prefix:inter-", 0, "inter", 0, 5), ("root:prec", 1, "pret", 5, 9), ("suffix:-er", 2, "er", 9, 11)],
                "inter-(在…之間) + prec/pret(評價、解釋) + -er/-or(人)",
            ),
            (
                "interested::adj",
                [("prefix:inter-", 0, "inter", 0, 5), ("root:ess", 1, "est", 5, 8)],
                "inter-(在…之間) + ess/est(存在、切身相關)",
            ),
            # Fix accomplish
            (
                "accomplish::v_n",
                [("prefix:ad-", 0, "ac", 0, 2), ("prefix:con-", 1, "com", 2, 5), ("root:plen", 2, "plish", 5, 10)],
                "ad-(朝向) + con-/com-(完全) + plen/ple(填滿)",
            ),
        ]
        for wkey, spans, rb in relinks:
            _replace_word_morphemes(cur, wkey, spans, rb)

        # Split root:leg -> root:leg_law / root:log
        for wkey, rb in (
            ("legal::adj", "leg/legis(法律) + -al(屬於…的)"),
            ("colleague::n", "con-/com-(共同) + leg/legis(委派、同僚)"),
            ("college::n", "con-/com-(共同) + leg/legis(委派、團體)"),
            ("delegate::n_v", "de-(向外) + leg/legis(委派) + -ate(動詞/名詞尾)"),
        ):
            _swap_word_morpheme(cur, wkey, "root:leg", "root:leg_law")
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))

        _swap_word_morpheme(cur, "dialect::n", "root:leg", "root:log")
        cur.execute(
            "UPDATE words SET root_breakdown = 'dia-(穿過、之間) + log/lect(說話、言詞)' WHERE word_key = 'dialect::n'"
        )

        # Split hostility & massive; remove dislike from root:like
        _swap_word_morpheme(cur, "hostility::n", "root:host", "root:host_enemy")
        cur.execute("UPDATE words SET root_breakdown = 'host(敵人) + -ity/-ty(性質)' WHERE word_key = 'hostility::n'")

        _swap_word_morpheme(cur, "massive::adj", "root:mass", "root:mass_lump")
        cur.execute("UPDATE words SET root_breakdown = 'mass(團塊、大量) + -ive/-ative(…的)' WHERE word_key = 'massive::adj'")

        cur.execute(
            "DELETE FROM word_morphemes WHERE word_id = (SELECT id FROM words WHERE word_key='dislike::v_n') AND morpheme_id = ?",
            (_get_morpheme_id(cur, "root:like"),),
        )
        cur.execute("UPDATE words SET root_breakdown = 'dis-(不) + like(喜歡)' WHERE word_key = 'dislike::v_n'")

        # Fix canonical_form on root:cid & root:pass and their words' root_breakdown
        cur.execute(
            "UPDATE morphemes SET canonical_form = 'cid/cis', variants_json = '[\"cid\",\"cis\"]' WHERE morpheme_key = 'root:cid'"
        )
        for wkey, rb in (
            ("concise::adj", "con-/com-(共同) + cid/cis(切)"),
            ("decision::n", "de-(切斷) + cid/cis(切、決定) + -tion/-sion(行為)"),
            ("decisive::adj", "de-(切斷) + cid/cis(切、決定) + -ive/-ative(具有…傾向的)"),
            ("precise::adj", "pre-(在…之前) + cid/cis(切)"),
            ("precision::n", "pre-(在…之前) + cid/cis(切) + -tion/-sion(行為)"),
        ):
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))

        cur.execute(
            "UPDATE morphemes SET canonical_form = 'pass', variants_json = '[\"pass\"]' WHERE morpheme_key = 'root:pass'"
        )
        for wkey in ("compass::n_v", "passage::n", "surpass::v", "underpass::n"):
            cur.execute(
                "UPDATE words SET root_breakdown = REPLACE(root_breakdown, 'pass/pat/pati', 'pass') WHERE word_key = ?",
                (wkey,),
            )

        # Clear folk etymologies
        folk_keys = ("chopstick::n", "chestnut::n_adj", "cockroach::n", "seesaw::n", "delay::n_v", "relay::n_v")
        fp = ",".join("?" for _ in folk_keys)
        cur.execute(f"DELETE FROM word_morphemes WHERE word_id IN (SELECT id FROM words WHERE word_key IN ({fp}))", folk_keys)
        cur.execute(f"UPDATE words SET root_breakdown = NULL WHERE word_key IN ({fp})", folk_keys)

        # Direct root_breakdown text fixes
        rb_exact = {
            "atom::n": "a-(不、無) + tom(切割)",
            "anonymous::adj": "an-(無、不) + onym(名字) + -ous/-ious(充滿…的)",
            "necessary::adj": "ne-(不) + ced/ceed/cess(退讓) + -ary/-ory(…的)",
            "polite::adj": "pol(磨光、文雅) + -ite(…的)",
            "witness::n_v": "wit(知曉、見證) + -ness(抽象名詞尾)",
            "emperor::n": "in-/im-(向內) + per(命令、統治) + -er/-or(人)",
            "parachute::n_v": "para-(防禦、阻擋) + chute(降落)",
            "parallel::adj_n_v": "para-(旁邊) + allel(彼此、相互)",
            "brunch::n": "breakfast(早餐) + lunch(午餐)",
            "miner::n": "mine(礦) + -er/-or(做…的人)",
            "opportunity::n": "ob-(朝向) + port(港口) + -ity/-ty(性質)",
        }
        for wkey, rb in rb_exact.items():
            cur.execute("UPDATE words SET root_breakdown = ? WHERE word_key = ?", (rb, wkey))

        rb_replaces = [
            ("desert::n_v", "sert(收拾)", "sert(連接、排列)"),
            ("insert::v_n", "sert(收拾)", "sert(連接、排列)"),
            ("redundancy::n", "-y(充滿…的)", "-cy(狀態)"),
            ("aboriginal::adj_n", "ab-(離開)", "ab-(從…起)"),
            ("discriminate::v", "crimin(罪行)", "crimin(辨別)"),
            ("disturb::v", "dis-(不)", "dis-(徹底)"),
            ("distress::n_v", "dis-(不)", "dis-(徹底)"),
            ("detect::v", "de-(向下)", "de-(揭開、去除)"),
            ("detach::v", "de-(向下)", "de-(分離)"),
            ("despair::n_v", "de-(向下)", "de-(失去)"),
            ("desperate::adj", "de-(向下)", "de-(失去)"),
            ("develop::v_n", "de-(向下)", "de-(展開)"),
            ("deliver::v", "de-(向下)", "de-(完全)"),
            ("declare::v", "de-(向下)", "de-(完全)"),
            ("dedicate::v", "de-(向下)", "de-(完全)"),
            ("demonstrate::v", "de-(向下)", "de-(加強)"),
            ("beneath::prep", "be-(使成為)", "be-(在…旁)"),
            ("besides::adv_prep", "be-(使成為)", "be-(在…旁)"),
            ("beyond::prep_adv", "be-(使成為)", "be-(在…旁)"),
            ("missionary::n_adj", "-ary/-ory(場所)", "-ary/-ory(人)"),
            ("secretary::n", "-ary/-ory(場所)", "-ary/-ory(人)"),
            ("salary::n", "-ary/-ory(場所)", "-ary/-ory(相關事物)"),
            ("anniversary::n", "-ary/-ory(場所)", "-ary/-ory(相關事物)"),
        ]
        for wkey, old_s, new_s in rb_replaces:
            cur.execute(
                "UPDATE words SET root_breakdown = REPLACE(root_breakdown, ?, ?) WHERE word_key = ?",
                (old_s, new_s, wkey),
            )

        dis_apart_keys = (
            "dissolve::v", "disrupt::v", "dimension::n", "distribute::v",
            "diligence::n", "diligent::adj", "dispense::v", "discourse::n",
            "discuss::v", "display::n_v", "dismiss::v", "distract::v",
            "distraction::n", "divert::v", "distinct::adj", "distinguish::v",
            "discriminate::v",
        )
        dp = ",".join("?" for _ in dis_apart_keys)
        cur.execute(
            f"UPDATE words SET root_breakdown = REPLACE(root_breakdown, 'dis-(不)', 'dis-(分開)') WHERE word_key IN ({dp})",
            dis_apart_keys,
        )

        ob_toward_keys = ("offer::v_n", "observe::v", "occur::v", "obvious::adj", "occupy::v", "omit::v")
        obp = ",".join("?" for _ in ob_toward_keys)
        cur.execute(
            f"UPDATE words SET root_breakdown = REPLACE(root_breakdown, 'ob-(對抗)', 'ob-(朝向)') WHERE word_key IN ({obp})",
            ob_toward_keys,
        )

        ary_adj_keys = (
            "voluntary::adj", "monetary::adj", "military::adj_n", "primary::adj",
            "secondary::adj", "ordinary::adj", "temporary::adj", "contemporary::adj_n",
            "imaginary::adj", "literary::adj", "compulsory::adj", "satisfactory::adj",
            "elementary::adj", "extraordinary::adj", "preliminary::adj_n", "stationary::adj",
            "solitary::adj_n", "customary::adj", "disciplinary::adj", "revolutionary::adj_n",
        )
        ap = ",".join("?" for _ in ary_adj_keys)
        cur.execute(
            f"UPDATE words SET root_breakdown = REPLACE(root_breakdown, '-ary/-ory(場所)', '-ary/-ory(…的)') WHERE word_key IN ({ap})",
            ary_adj_keys,
        )

        # Morpheme metadata fixes (P1/P2)
        morph_meta = {
            "root:leg": {
                "meaning_zh": "選擇、收集、閱讀",
                "memory_tip": "挑選、收集與閱讀：select(挑選)、collect(收集)、elect(選舉)、lecture(演講)、intelligent(聰明的)。",
            },
            "root:inter": {
                "memory_tip": "源自拉丁文 internus（內部的）：internal(內部的、國內的)。",
            },
            "root:crat": {"meaning_zh": "統治、權力"},
            "root:clear": {"meaning_zh": "清楚的、明亮的"},
            "root:fund": {
                "memory_tip": "源自拉丁文 fundus（底部、基礎）：foundation(基礎)、founder(創辦人)、profound(深奧的)。",
            },
            "root:round": {
                "memory_tip": "源自法文／拉丁文圓形之意：around(周圍)、roundabout(迂迴的)。",
            },
            "root:commun": {
                "memory_tip": "共享與溝通：common(共同的)、communicate(溝通)、community(社區)。",
            },
            "root:sed": {
                "memory_tip": "坐下與定居：president(總統)、resident(居民)、session(會議)、obsess(著迷)。",
            },
            "prefix:fore-": {
                "memory_tip": "在前方或預測：forecast(預報)、forehead(額頭)、foresee(預見)。",
            },
        }
        for mkey, fields in morph_meta.items():
            set_clause = ", ".join(f"{k} = ?" for k in fields)
            cur.execute(
                f"UPDATE morphemes SET {set_clause} WHERE morpheme_key = ?",
                (*fields.values(), mkey),
            )

        # P3: Fix 9 truncated matched_surface spans
        span_fixes: list[tuple[str, str, str, int, int]] = [
            ("administrator::n", "root:ministr", "ministr", 2, 9),
            ("ambassador::n", "root:ambass", "ambass", 0, 6),
            ("abound::v", "prefix:ab-", "ab", 0, 2),
            ("enemy::n", "prefix:in-", "en", 0, 2),
            ("enemy::n", "root:mic", "em", 2, 4),
            ("treasure::n_v", "root:thesaur", "treas", 0, 5),
            ("intrigue::n_v", "root:tricare", "trigue", 2, 8),
            ("balance::n_v", "prefix:bi-", "ba", 0, 2),
            ("balance::n_v", "root:lanc", "lance", 2, 7),
            ("semester::n", "root:mensis", "mester", 2, 8),
            ("astonish::v_n", "prefix:ex-", "as", 0, 2),
            ("astonish::v_n", "root:tonare", "ton", 2, 5),
        ]
        for wkey, mkey, surf, s, e in span_fixes:
            row = cur.execute("SELECT id, word FROM words WHERE word_key = ?", (wkey,)).fetchone()
            if not row:
                raise RuntimeError(f"Missing {wkey}")
            wid, wtxt = row
            if wtxt[s:e].lower() != surf.lower():
                raise RuntimeError(f"Span mismatch {wkey}: {wtxt}[{s}:{e}] != {surf}")
            mid = _get_morpheme_id(cur, mkey)
            cur.execute(
                "UPDATE word_morphemes SET matched_surface = ?, span_start = ?, span_end = ? WHERE word_id = ? AND morpheme_id = ?",
                (surf, s, e, wid, mid),
            )
        stats["span_fixes"] = len(span_fixes)

        # P3: Merge remaining duplicate roots
        merge_pairs = [
            ("root:ministr", "root:minister"),
            ("root:pret", "root:prec"),
            ("root:merg", "root:merge"),
            ("root:pare", "root:par_prepare"),
            ("root:pair", "root:par_prepare"),
            ("root:caput", "root:capit"),
            ("root:famili", "root:fam"),
            ("root:tex", "root:text"),
            ("root:simpl", "root:simple"),
            ("root:olesc", "root:olere"),
            ("root:elem", "root:element"),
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
