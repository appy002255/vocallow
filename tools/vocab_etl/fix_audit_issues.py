"""Apply data quality fixes identified during the vocabulary DB audit."""
from __future__ import annotations

import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"


def _get_word_id(cur: sqlite3.Cursor, word_key: str) -> int:
    row = cur.execute("SELECT id, word FROM words WHERE word_key = ?", (word_key,)).fetchone()
    if not row:
        raise RuntimeError(f"Expected word_key not found: {word_key}")
    return row[0]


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


def _merge_morpheme(cur: sqlite3.Cursor, old_key: str, target_key: str) -> int:
    old_row = cur.execute("SELECT id FROM morphemes WHERE morpheme_key = ?", (old_key,)).fetchone()
    if not old_row:
        return 0
    old_id = old_row[0]
    target_id = _get_morpheme_id(cur, target_key)
    cur.execute(
        """
        UPDATE OR IGNORE word_morphemes
        SET morpheme_id = ?
        WHERE morpheme_id = ?
        """,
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
        # A1. Upsert missing roots
        _upsert_morpheme(
            cur,
            morpheme_key="root:lud",
            mtype="root",
            canonical_form="lud/lus",
            variants=["lud", "lus"],
            meaning_zh="玩弄、戲弄",
            meaning_en="play, mock",
            origin="Latin",
            memory_tip="拉丁字根 ludere 表遊戲或戲弄：illusion(幻覺)、delusion(妄想)、allude(暗指)。",
        )
        _upsert_morpheme(
            cur,
            morpheme_key="root:cern",
            mtype="root",
            canonical_form="cern/cret",
            variants=["cern", "cret", "cree"],
            meaning_zh="分開、辨別",
            meaning_en="separate, sift, distinguish",
            origin="Latin",
            memory_tip="拉丁字根 cernere 表分開篩選與辨別：secret(分開藏起→秘密)、discreet(明辨謹慎)、concern(關切)、discern(辨別)。",
        )

        # A2. Fix mis-linked words & their word_morphemes + root_breakdown
        word_relinks: list[tuple[str, list[tuple[str, int, str, int, int]], str]] = [
            (
                "election::n",
                [("prefix:ex-", 0, "e", 0, 1), ("root:leg", 1, "lect", 1, 5), ("suffix:-tion", 2, "ion", 5, 8)],
                "e-(向外) + leg/lect(挑選) + -tion/-sion(行為)",
            ),
            (
                "illusion::n",
                [("prefix:in-", 0, "il", 0, 2), ("root:lud", 1, "lus", 2, 5), ("suffix:-tion", 2, "ion", 5, 8)],
                "il-(向內) + lud/lus(戲弄) + -tion/-sion(行為)",
            ),
            (
                "dessert::n",
                [("prefix:dis-", 0, "des", 0, 3), ("root:serv", 1, "sert", 3, 7)],
                "dis-(除去) + serv(上菜、服侍)",
            ),
            (
                "secret::adj_n",
                [("prefix:se-", 0, "se", 0, 2), ("root:cern", 1, "cret", 2, 6)],
                "se-(分開) + cern/cret(分開、篩選)",
            ),
            (
                "discreet::adj",
                [("prefix:dis-", 0, "dis", 0, 3), ("root:cern", 1, "cree", 3, 7)],
                "dis-(分開) + cern/cret(辨別)",
            ),
            (
                "portray::v",
                [("prefix:pro-", 0, "por", 0, 3), ("root:tract", 1, "tray", 3, 7)],
                "pro-(向前) + tract/tray(拉、描繪)",
            ),
            (
                "oblige::v",
                [("prefix:ob-", 0, "ob", 0, 2), ("root:ligare", 1, "lige", 2, 6)],
                "ob-(朝向) + ligare(綁、束縛)",
            ),
        ]
        for wkey, spans, rb in word_relinks:
            _replace_word_morphemes(cur, wkey, spans, rb)

        cur.execute(
            "UPDATE words SET root_breakdown = ? WHERE word_key = ?",
            ("de-(向下) + cid/cas/cad(落下)", "decay::n_v"),
        )
        cur.execute(
            "UPDATE words SET root_breakdown = ? WHERE word_key = ?",
            ("re-(向後) + lic/linqu(留下)", "relic::n"),
        )
        stats["relinked_words"] = len(word_relinks) + 2

        # Remove folk-etymology / broken breakdowns
        folk_words = ("mushroom", "nickname", "asleep", "sincere", "curfew")
        placeholders = ",".join("?" for _ in folk_words)
        cur.execute(
            f"DELETE FROM word_morphemes WHERE word_id IN (SELECT id FROM words WHERE word_lower IN ({placeholders}))",
            folk_words,
        )
        cur.execute(
            f"UPDATE words SET root_breakdown = NULL WHERE word_lower IN ({placeholders})",
            folk_words,
        )
        stats["cleared_folk_etymology"] = cur.rowcount

        # A3. Fix buggy morpheme metadata & merge duplicates
        merged = 0
        merged += _merge_morpheme(cur, "root:rotate", "root:rot")
        merged += _merge_morpheme(cur, "root:beaut", "root:beauti")
        stats["merged_morphemes"] = merged

        morpheme_updates = [
            (
                "root:sert",
                {
                    "meaning_zh": "連接、排列",
                    "origin": "Latin",
                    "memory_tip": "拉丁字根 serere 表連接、編排：insert(插入)、desert(脫離連結→遺棄)、exert(施展)。",
                },
            ),
            (
                "root:cret",
                {
                    "origin": "Latin",
                    "memory_tip": "拉丁字根 crescere 表生長、凝結：concrete(凝結成體→具體的、水泥)。",
                },
            ),
            (
                "root:lic",
                {
                    "meaning_zh": "留下、遺留",
                    "meaning_en": "leave behind",
                    "origin": "Latin",
                    "memory_tip": "源自拉丁文 linquere（留下）：relic(遺留下來的古物、遺跡)、relinquish(放棄)。",
                },
            ),
            (
                "root:come",
                {
                    "origin": "Old English",
                    "memory_tip": "古英語原生字根表來到、成為：become(變成)、welcome(歡迎)、overcome(克服)。",
                },
            ),
            (
                "root:rot",
                {
                    "origin": "Latin",
                    "memory_tip": "源自拉丁文 rota（輪子）：rotate(旋轉)、rotation(自轉、輪換)。",
                },
            ),
            (
                "root:beauti",
                {
                    "canonical_form": "beaut",
                    "variants_json": json.dumps(["beaut", "beauti"], ensure_ascii=False),
                    "origin": "Old French/Latin",
                    "memory_tip": "源自古法語 beaute（美麗）：beauty(美)、beautiful(美麗的)、beautify(美化)。",
                },
            ),
            (
                "root:bound",
                {
                    "meaning_zh": "邊界、界線",
                },
            ),
            (
                "root:fici",
                {
                    "meaning_zh": "表面、面貌",
                    "origin": "Latin",
                    "memory_tip": "源自拉丁文 facies（表面、外觀）：superficial(膚淺的、表面的)。",
                },
            ),
            ("root:cracy", {"origin": "Greek"}),
            ("root:free", {"origin": "Old English"}),
            ("root:harm", {"origin": "Old English"}),
            ("root:slip", {"origin": "Old English"}),
            ("root:name", {"origin": "Old English"}),
        ]
        for mkey, fields in morpheme_updates:
            set_clause = ", ".join(f"{col} = ?" for col in fields)
            cur.execute(
                f"UPDATE morphemes SET {set_clause} WHERE morpheme_key = ?",
                (*fields.values(), mkey),
            )
        stats["updated_morphemes"] = len(morpheme_updates)

        # Check root:pros linkage (re-link only if prosperity/prosperous)
        pros_links = cur.execute(
            """
            SELECT w.word_key, w.word_lower
            FROM word_morphemes wm
            JOIN morphemes m ON m.id = wm.morpheme_id
            JOIN words w ON w.id = wm.word_id
            WHERE m.morpheme_key = 'root:pros'
            """
        ).fetchall()
        for wkey, wlow in pros_links:
            if wlow == "prosperity":
                _replace_word_morphemes(
                    cur,
                    wkey,
                    [("prefix:pro-", 0, "pro", 0, 3), ("root:sper", 1, "sper", 3, 7), ("suffix:-ity", 2, "ity", 7, 10)],
                    "pro-(向前) + sper(希望) + -ity/-ty(性質)",
                )
            elif wlow == "prosperous":
                _replace_word_morphemes(
                    cur,
                    wkey,
                    [("prefix:pro-", 0, "pro", 0, 3), ("root:sper", 1, "sper", 3, 7), ("suffix:-ous", 2, "ous", 7, 10)],
                    "pro-(向前) + sper(希望) + -ous/-ious(充滿…的)",
                )

        # A4. Recalculate word_count & prune orphaned morphemes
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

        # B1. Strip false [n.] definitions from 18 pure-verb v./(n.) entries
        pure_verbs = (
            "achieve", "adjust", "advertise", "agree", "astonish", "attach",
            "attain", "employ", "encourage", "enroll", "entertain", "imprison",
            "improve", "invest", "postpone", "replace", "retire", "settle",
        )
        vp = ",".join("?" for _ in pure_verbs)
        rows = cur.execute(
            f"SELECT id, word_key, zh_meaning FROM words WHERE word_lower IN ({vp}) AND pos LIKE '%(n.)%'",
            pure_verbs,
        ).fetchall()
        if len(rows) != len(pure_verbs):
            raise RuntimeError(f"Expected {len(pure_verbs)} pure-verb (n.) rows, found {len(rows)}")
        stripped = 0
        for wid, wkey, zh in rows:
            new_zh = re.sub(r"；\s*\[n\.\].*$", "", zh).strip()
            if new_zh != zh:
                cur.execute("UPDATE words SET zh_meaning = ? WHERE id = ?", (new_zh, wid))
                stripped += 1
        stats["stripped_false_noun_zh"] = stripped

        # B2-B6. Specific word fixes
        cur.execute(
            """
            UPDATE words
            SET zh_meaning = '[v.] 使滿足',
                ipa = '/kənˈtɛnt/',
                kk_phonetic = '[kənˈtɛnt]'
            WHERE word_key = 'content::v_n'
            """
        )
        if cur.rowcount != 1:
            raise RuntimeError("content::v_n update did not match 1 row")

        cur.execute(
            "UPDATE words SET zh_meaning = '[adv.] 向前地；往前方' WHERE word_key = 'forward::adv'"
        )
        if cur.rowcount != 1:
            raise RuntimeError("forward::adv update did not match 1 row")

        cur.execute(
            """
            UPDATE words
            SET en_definition = 'A determiner (a, an, or the) used before a noun to indicate definiteness or indefiniteness.'
            WHERE word_key = 'appendix:pos_terms::article'
            """
        )
        if cur.rowcount != 1:
            raise RuntimeError("appendix:pos_terms::article update did not match 1 row")

        cur.execute(
            """
            UPDATE words
            SET en_definition = 'A problem or delay that stops or reverses progress for some time.',
                example_zh = '一場突如其來的陣雨是我們校運會的一個小挫折。'
            WHERE word_key = 'setback::n'
            """
        )
        if cur.rowcount != 1:
            raise RuntimeError("setback::n update did not match 1 row")

        cur.execute(
            "UPDATE words SET zh_meaning = REPLACE(zh_meaning, '準許', '准許') WHERE zh_meaning LIKE '%準許%'"
        )
        stats["fixed_zhunxu_typo"] = cur.rowcount

        # C1-C3. Example sentences & exam question fixes
        cur.execute(
            """
            UPDATE words
            SET example_en = 'Gas prices have been moving upward steadily over the past few months.',
                example_zh = '過去幾個月來，汽油價格一直穩定向上攀升。'
            WHERE word_key = 'upward::adv'
            """
        )
        if cur.rowcount != 1:
            raise RuntimeError("upward::adv update did not match 1 row")

        cur.execute(
            """
            UPDATE words
            SET example_en = REPLACE(example_en, 'during the last quarter year', 'during the last quarter')
            WHERE word_key = 'upward::adj'
            """
        )
        if cur.rowcount != 1:
            raise RuntimeError("upward::adj update did not match 1 row")

        cur.execute(
            """
            UPDATE word_exam_questions
            SET stem_en = REPLACE(stem_en, 'keywords help you', 'keywords helps you')
            WHERE exam_year = 111 AND question_no = 5 AND stem_en LIKE '%keywords help you%'
            """
        )
        stats["fixed_exam_questions"] = cur.rowcount

        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()

    return stats


if __name__ == "__main__":
    result = apply_fixes()
    print(json.dumps(result, ensure_ascii=False, indent=2))
