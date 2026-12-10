#!/usr/bin/env python3
"""Comprehensive Unit & Integration Tests for GXTRO Vocallow Phase 0 ETL Pipeline."""

from __future__ import annotations

import json
import shutil
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Any

ETL_DIR = Path(__file__).resolve().parents[1]
WORKSPACE_ROOT = Path(__file__).resolve().parents[3]
if str(ETL_DIR) not in sys.path:
    sys.path.insert(0, str(ETL_DIR))

from build_seed_db import build_seed_database, sync_seed_into_app_db  # noqa: E402
from enrich_vocab import (  # noqa: E402
    CURATED_MORPHEME_GLOSSARY,
    MorphemeSpan,
    align_morpheme_spans,
    arpabet_to_ipa,
    arpabet_to_kk,
    enrich_batch_with_llm,
    enrich_dataset,
    has_simplified_residual,
    to_taiwan_traditional,
    validate_morpheme_spans,
)
from parse_ceec_pdf import (  # noqa: E402
    VALID_APPENDIX_CATEGORIES,
    heal_wrapped_lines,
    make_word_key,
    normalize_ascii_quotes,
    parse_appendix_text,
    parse_ceec_entry,
    parse_ceec_pdf,
)


class TestCeecHeadwordParser(unittest.TestCase):
    """Test all 6 CEEC 111 special headword notation patterns."""

    def test_parenthetical_derivative_suffix(self) -> None:
        w = parse_ceec_entry("agree(ment)", "v./(n.)", 1)
        self.assertEqual(w.word, "agree")
        self.assertEqual(w.raw_headword, "agree(ment)")
        self.assertEqual(w.pos, "v./(n.)")
        self.assertEqual(w.word_key, "agree::v_n")
        self.assertEqual(w.derived_forms, [{"word": "agreement", "pos": "n."}])
        self.assertEqual(w.variants, [])

    def test_parenthetical_derivative_full_override(self) -> None:
        w = parse_ceec_entry("argue(argument)", "v./(n.)", 2)
        self.assertEqual(w.word, "argue")
        self.assertEqual(w.derived_forms, [{"word": "argument", "pos": "n."}])

    def test_parenthetical_same_pos_derivative(self) -> None:
        w = parse_ceec_entry("capital(ism)", "n.", 3)
        self.assertEqual(w.word, "capital")
        self.assertEqual(w.derived_forms, [{"word": "capitalism", "pos": "n."}])

    def test_combined_parenthetical_and_slash_variant(self) -> None:
        w = parse_ceec_entry("advertise(ment)/ad", "v./(n.)", 3)
        self.assertEqual(w.word, "advertise")
        self.assertEqual(w.raw_headword, "advertise(ment)/ad")
        self.assertEqual(w.variants, ["ad"])
        self.assertEqual(w.derived_forms, [{"word": "advertisement", "pos": "n."}])
        self.assertEqual(w.word_key, "advertise::v_n")

    def test_multi_slash_variants_and_okay_override(self) -> None:
        chair = parse_ceec_entry("chairperson/chair/chairman/chairwoman", "n.", 6)
        self.assertEqual(chair.word, "chairperson")
        self.assertEqual(chair.variants, ["chair", "chairman", "chairwoman"])

        ok = parse_ceec_entry("O.K./OK/okay", "adj./adv./n./v.", 1)
        self.assertEqual(ok.word, "okay")
        self.assertEqual(ok.variants, ["O.K.", "OK"])
        self.assertEqual(ok.word_key, "okay::adj_adv_n_v")

    def test_plural_parenthesis_and_tts_override(self) -> None:
        chop = parse_ceec_entry("chopstick(s)", "n.", 2)
        self.assertEqual(chop.word, "chopstick")
        self.assertEqual(chop.variants, ["chopsticks"])
        self.assertEqual(chop.tts_text, "chopsticks")

        sav = parse_ceec_entry("saving(s)", "n.", 3)
        self.assertEqual(sav.word, "saving")
        self.assertEqual(sav.variants, ["savings"])
        self.assertEqual(sav.tts_text, "savings")

    def test_pronoun_inflections(self) -> None:
        he = parse_ceec_entry("he (him, his, himself)", "pron.", 1)
        self.assertEqual(he.word, "he")
        self.assertEqual(he.inflections, ["him", "his", "himself"])
        self.assertEqual(he.derived_forms, [])
        self.assertEqual(he.word_key, "he::pron")

    def test_diacritics_and_curly_apostrophe(self) -> None:
        cafe = parse_ceec_entry("café/cafe", "n.", 3)
        self.assertEqual(cafe.word, "café")
        self.assertEqual(cafe.word_lower, "cafe")
        self.assertEqual(cafe.variants, ["cafe"])
        self.assertEqual(cafe.word_key, "cafe::n")

        oclock = parse_ceec_entry("o’clock", "adv.", 1)
        self.assertEqual(oclock.word, "o'clock")
        self.assertEqual(oclock.word_lower, "o'clock")


class TestLineWrapHealingAndAppendix(unittest.TestCase):
    """Test PDF line-wrap healing and all 9 Appendix categories."""

    def test_heal_all_ceec_wrap_anomalies(self) -> None:
        raw_lines = [
            "依字母排序  C",
            "71",
            "C",
            "calm v./adj./n 2",
            "accomplish(ment) v./(n.)",
            "4",
            "chairperson/chair/",
            "chairman/",
            "chairwoman n. 6",
            "neither adj./adv./pron./",
            "conj. 2",
            "sportsman/sportswoma",
            "n n. 6",
            "they (them, their,",
            "theirs, themselves)",
            "pron. 1",
        ]
        entries, unparsed = heal_wrapped_lines(raw_lines)
        self.assertEqual(unparsed, [])
        self.assertEqual(len(entries), 6)

        parsed = [parse_ceec_entry(h, p, l) for h, p, l in entries]
        by_word = {w.word: w for w in parsed}
        self.assertEqual(by_word["calm"].pos, "v./adj./n.")
        self.assertEqual(by_word["accomplish"].gsat_level, 4)
        self.assertEqual(by_word["chairperson"].variants, ["chair", "chairman", "chairwoman"])
        self.assertEqual(by_word["neither"].pos, "adj./adv./pron./conj.")
        self.assertEqual(by_word["sportsman"].variants, ["sportswoman"])
        self.assertEqual(by_word["they"].inflections, ["them", "their", "theirs", "themselves"])

    def test_parse_all_nine_appendix_categories(self) -> None:
        sample_appendix = """
附錄
104
附錄
Cardinal Numbers
one, twenty-
three, one hundred
Ordinal Numbers
first, twenty-first
Days of the Week
Monday/Mon., Sunday/Sun.
Months
January/Jan., May
Seasons
spring, autumn/fall
Countries and Areas
Taiwan, (the) Philippines, (the) United
Kingdom, etc.
Continents
Asia, North America
The Principal Oceans of the World
(the) Pacific Ocean, (the) Indian Ocean
Religions
Buddhism/Buddhist, Eastern
Orthodoxy/Eastern Orthodox, etc.
Parts of Speech
adjective/adj., verb/v., etc.
"""
        items = parse_appendix_text(sample_appendix)
        cats = {w.appendix_category for w in items}
        self.assertEqual(cats, set(VALID_APPENDIX_CATEGORIES))

        words_by_key = {w.word_key: w for w in items}
        self.assertIn("appendix:numbers::twenty-three", words_by_key)
        self.assertIn("appendix:months::may", words_by_key)
        self.assertIn("appendix:countries_regions::united_kingdom", words_by_key)
        self.assertIn("appendix:religions::eastern_orthodoxy", words_by_key)
        # Ensure 'etc.' was stripped
        self.assertFalse(any(w.word.lower().startswith("etc") for w in items))
        # Ensure appendix namespace never collides with core 'may'
        self.assertNotEqual(
            make_word_key("May", "n.", appendix_category="months"),
            make_word_key("may", "aux."),
        )


class TestEnrichmentAndSpanValidator(unittest.TestCase):
    """Test phonetic conversion, Taiwan TC normalization, span alignment & validation, and LLM batch hook."""

    def test_arpabet_to_ipa_and_kk(self) -> None:
        ipa = arpabet_to_ipa("P R IH0 D IH1 K T")
        kk = arpabet_to_kk("P R IH0 D IH1 K T")
        self.assertEqual(ipa, "/prɪˈdɪkt/")
        self.assertEqual(kk, "[prɪˈdɪkt]")

    def test_taiwan_traditional_and_quote_normalization(self) -> None:
        tw = to_taiwan_traditional("这个软件可以处理信息和土豆数据")
        self.assertIn("軟體", tw)
        self.assertIn("資訊", tw)
        self.assertIn("馬鈴薯", tw)
        self.assertFalse(has_simplified_residual(tw))
        self.assertTrue(has_simplified_residual("这是简体"))
        self.assertEqual(normalize_ascii_quotes("It’s “great”"), 'It\'s "great"')

    def test_morpheme_span_alignment_and_validation(self) -> None:
        spans, errs = align_morpheme_spans("invisible", ["in-"], ["vis"], ["-ible"])
        self.assertEqual(errs, [])
        self.assertEqual(len(spans), 3)
        self.assertEqual([(s.matched_surface, s.span_start, s.span_end) for s in spans], [("in", 0, 2), ("vis", 2, 5), ("ible", 5, 9)])
        self.assertEqual(validate_morpheme_spans("invisible", spans), [])

        # Backtracking prevents assimilated allomorph `ag` from starving `gree` in `agree`
        ag_spans, ag_errs = align_morpheme_spans("agree", ["ad-"], ["gree"], [])
        self.assertEqual(ag_errs, [])
        self.assertEqual([(s.matched_surface, s.span_start, s.span_end) for s in ag_spans], [("a", 0, 1), ("gree", 1, 5)])
        self.assertEqual(validate_morpheme_spans("agree", ag_spans), [])

        # Reject invalid/overlapping or mismatched spans deterministically
        bad_spans = [
            MorphemeSpan("prefix:pre", 0, "pre", 0, 3),
            MorphemeSpan("root:dict", 1, "dict", 2, 6),  # overlaps prev_end=3
        ]
        bad_errs = validate_morpheme_spans("predict", bad_spans)
        self.assertTrue(any("overlapping_span" in e for e in bad_errs))

        wrong_surface = [MorphemeSpan("root:dict", 0, "xyz", 3, 6)]
        self.assertTrue(any("surface_mismatch" in e for e in validate_morpheme_spans("predict", wrong_surface)))

    def test_batch_llm_enricher_with_mock_client(self) -> None:
        class MockLlm:
            def complete_json(self, system_prompt: str, user_payload: dict[str, Any]) -> dict[str, Any]:
                return {
                    "items": [
                        {
                            "word_key": "predict::v",
                            "zh_meaning": "預測；預言",
                            "example_en": "Scientists can’t predict earthquakes accurately yet.",
                            "example_zh": "科學家目前還無法準確預測地震。",
                            "prefixes": ["pre-"],
                            "roots": ["dict"],
                            "suffixes": [],
                            "root_breakdown": "pre-(預先) + dict(說) → 預先說出來",
                            "synonyms": ["forecast"],
                            "notes": "常見衍生字 prediction",
                        }
                    ]
                }

        raw_batch = [
            {
                "word_key": "predict::v",
                "word": "predict",
                "raw_headword": "predict",
                "pos": "v.",
                "gsat_level": 3,
                "derived_forms": [],
            }
        ]
        updated, warns = enrich_batch_with_llm(raw_batch, MockLlm())
        self.assertEqual(warns, [])
        # Curly apostrophe normalized to ASCII "'"
        self.assertEqual(updated[0]["example_en"], "Scientists can't predict earthquakes accurately yet.")
        self.assertEqual(len(updated[0]["morpheme_spans"]), 2)


class TestSqliteBuildAndLosslessAttachUpgrade(unittest.TestCase):
    """Test SQLite seed build, FTS5 variant/diacritic search, and zero-data-loss ATTACH upgrade."""

    def _make_sample_payload(self, advertise_meaning: str, include_transport: bool = True, include_new_word: bool = False) -> dict[str, Any]:
        words = [
            parse_ceec_entry("predict", "v.", 3).__dict__,
            parse_ceec_entry("advertise(ment)/ad", "v./(n.)", 3).__dict__,
            parse_ceec_entry("chopstick(s)", "n.", 2).__dict__,
            parse_ceec_entry("he (him, his, himself)", "pron.", 1).__dict__,
            parse_ceec_entry("café/cafe", "n.", 3).__dict__,
            parse_ceec_entry("airplane/plane", "n.", 1).__dict__,
        ]
        if include_transport:
            words.append(parse_ceec_entry("transport", "n./v.", 3).__dict__)
        if include_new_word:
            words.append(parse_ceec_entry("inspect", "v.", 4).__dict__)

        payload = {
            "schema_version": 1,
            "deck_meta": {"pack_id": "test-pack", "version": "1.0.0"},
            "words": words,
        }
        enriched, errs = enrich_dataset(payload)
        self.assertEqual(errs, [])
        for w in enriched["words"]:
            if w["word_key"] == "advertise::v_n":
                w["zh_meaning"] = advertise_meaning
        return enriched

    def test_seed_db_fts5_and_schema(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            seed_db = tmp_dir / "seed.sqlite"
            manifest_path = tmp_dir / "seed_manifest.json"
            payload = self._make_sample_payload("[v.] 登廣告；[n.] 廣告")
            manifest = build_seed_database(payload, seed_db, manifest_path)

            self.assertEqual(manifest["stats"]["total_words"], 7)
            self.assertTrue(manifest_path.exists())

            conn = sqlite3.connect(str(seed_db))
            try:
                # Verify kk_phonetic & tts_text persisted
                row = conn.execute(
                    "SELECT ipa, kk_phonetic, tts_text FROM words WHERE word_key = 'chopstick::n'"
                ).fetchone()
                self.assertEqual(row, ("/ˈtʃɑːpstɪk/", "[ˈtʃɑpstɪk]", "chopsticks"))

                # Verify nullable stability/difficulty in user_word_progress
                conn.execute(
                    "INSERT INTO user_word_progress(word_key, status, fsrs_state, stability, difficulty, updated_at) "
                    "VALUES ('predict::v', 'new', 0, NULL, NULL, 1000)"
                )

                # Verify morphemes.word_count updated
                dict_cnt = conn.execute(
                    "SELECT word_count FROM morphemes WHERE morpheme_key = 'root:dict'"
                ).fetchone()[0]
                self.assertEqual(dict_cnt, 1)

                # Verify FTS5 hits across variants, derived forms, inflections, and diacritics
                for query, expected_key in [
                    ("plane", "airplane::n"),
                    ("ad", "advertise::v_n"),
                    ("advertisement", "advertise::v_n"),
                    ("chopsticks", "chopstick::n"),
                    ("himself", "he::pron"),
                    ("cafe", "cafe::n"),
                ]:
                    hits = [
                        r[0]
                        for r in conn.execute(
                            "SELECT w.word_key FROM words_fts f JOIN words w ON w.id = f.rowid "
                            "WHERE words_fts MATCH ?",
                            (query,),
                        ).fetchall()
                    ]
                    self.assertIn(expected_key, hits, f"FTS5 failed to match '{query}' -> '{expected_key}'")
            finally:
                conn.close()

    def test_lossless_attach_upgrade_preserves_progress_and_remaps_morpheme_ids(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            seed_v1 = tmp_dir / "seed_v1.sqlite"
            seed_v2 = tmp_dir / "seed_v2.sqlite"
            app_db = tmp_dir / "app_main.sqlite"

            # Build v1 and initialize app_main.sqlite from v1
            build_seed_database(
                self._make_sample_payload("[v.] 舊版廣告釋義", include_transport=True, include_new_word=False),
                seed_v1,
            )
            shutil.copyfile(seed_v1, app_db)

            # Simulate user activity on app_main.sqlite:
            # 1) Add custom word + delete/re-insert to shift autoincrement IDs relative to seed_v2
            # 2) Record learned + starred progress + study_session + review_logs
            conn = sqlite3.connect(str(app_db))
            with conn:
                conn.execute(
                    """
                    INSERT INTO words (
                      word_key, raw_headword, word, word_lower, pos, zh_meaning,
                      gsat_level, source, is_active, created_at, updated_at
                    ) VALUES ('my_custom::n', 'my_custom', 'my_custom', 'my_custom', 'n.', '自訂筆記單字', 0, 'user_custom', 1, 1000, 1000)
                    """
                )
                conn.execute(
                    """
                    INSERT INTO user_word_progress (
                      word_key, status, is_starred, known_count, fsrs_state,
                      stability, difficulty, due_at, updated_at
                    ) VALUES ('advertise::v_n', 'learned', 1, 4, 2, 12.5, 4.2, 9999999999, 2000)
                    """
                )
                conn.execute(
                    "INSERT INTO study_sessions (id, deck_type, started_at, total_cards, known_swipes) "
                    "VALUES ('sess-1', 'daily_mix', 1500, 1, 1)"
                )
                conn.execute(
                    "INSERT INTO review_logs (session_id, word_key, action, fsrs_rating, reviewed_at) "
                    "VALUES ('sess-1', 'advertise::v_n', 'swipe_right_known', 3, 2000)"
                )
            conn.close()

            # Build v2: updated advertise meaning, removed transport, added inspect (which has in- + spect)
            build_seed_database(
                self._make_sample_payload("[v.] 新版宣傳；[n.] 商業廣告", include_transport=False, include_new_word=True),
                seed_v2,
            )

            # Execute lossless ATTACH sync!
            sync_seed_into_app_db(app_db, seed_v2)

            conn = sqlite3.connect(str(app_db))
            try:
                # 1. User progress & review_logs 100% preserved
                prog = conn.execute(
                    "SELECT status, is_starred, known_count, stability, difficulty, due_at "
                    "FROM user_word_progress WHERE word_key = 'advertise::v_n'"
                ).fetchone()
                self.assertEqual(prog, ("learned", 1, 4, 12.5, 4.2, 9999999999))
                log_cnt = conn.execute("SELECT COUNT(*) FROM review_logs WHERE word_key = 'advertise::v_n'").fetchone()[0]
                self.assertEqual(log_cnt, 1)

                # 2. Custom user word untouched
                custom_active = conn.execute("SELECT is_active FROM words WHERE word_key = 'my_custom::n'").fetchone()[0]
                self.assertEqual(custom_active, 1)

                # 3. Removed bundled word soft-hidden (not hard deleted)
                transport_active = conn.execute("SELECT is_active FROM words WHERE word_key = 'transport::n_v'").fetchone()[0]
                self.assertEqual(transport_active, 0)

                # 4. New word 'inspect::v' added AND its word_morphemes accurately remapped to main IDs!
                inspect_morphemes = conn.execute(
                    """
                    SELECT m.morpheme_key, wm.matched_surface, wm.span_start, wm.span_end
                    FROM word_morphemes wm
                    JOIN words w ON w.id = wm.word_id
                    JOIN morphemes m ON m.id = wm.morpheme_id
                    WHERE w.word_key = 'inspect::v'
                    ORDER BY wm.order_index
                    """
                ).fetchall()
                self.assertEqual(
                    inspect_morphemes,
                    [("prefix:in", "in", 0, 2), ("root:spect", "spect", 2, 7)],
                )

                # 5. FTS5 rebuilt and matches NEW Chinese meaning
                fts_hits = [
                    r[0]
                    for r in conn.execute(
                        "SELECT w.word_key FROM words_fts f JOIN words w ON w.id = f.rowid "
                        "WHERE words_fts MATCH '商業廣告'"
                    ).fetchall()
                ]
                self.assertIn("advertise::v_n", fts_hits)
            finally:
                conn.close()


class TestRealCeec111PdfIntegration(unittest.TestCase):
    """Integration test against the real official CEEC 111 PDF in workspace root."""

    PDF_PATH = WORKSPACE_ROOT / "高中英文參考詞彙表(111學年度起適用).pdf"

    @unittest.skipUnless(PDF_PATH.exists(), "CEEC 111 PDF not present in workspace root")
    def test_real_ceec_111_pdf_parse_accuracy(self) -> None:
        words, audit, backend = parse_ceec_pdf(self.PDF_PATH)
        self.assertIn(backend, ("pdfplumber", "pypdf"))

        unparsed = [a for a in audit if a["issue"] == "unparsed_line"]
        self.assertEqual(unparsed, [], f"Unexpected unparsed lines: {unparsed[:5]}")

        core = [w for w in words if not w.appendix_category]
        appendix = [w for w in words if w.appendix_category]

        # Official CEEC 111 has 6,012 core entries (1,002 per level) + 154 appendix entries
        self.assertEqual(len(core), 6012)
        for lv in range(1, 7):
            lv_cnt = sum(1 for w in core if w.gsat_level == lv)
            self.assertEqual(lv_cnt, 1002, f"Unexpected count for Level {lv}")

        self.assertEqual(len(appendix), 154)
        self.assertEqual({w.appendix_category for w in appendix}, set(VALID_APPENDIX_CATEGORIES))

        # Spot-check real tricky CEEC entries
        by_key = {w.word_key: w for w in words}
        self.assertIn("sportsman::n", by_key)
        self.assertEqual(by_key["sportsman::n"].variants, ["sportswoman"])
        self.assertEqual(by_key["calm::v_adj_n"].pos, "v./adj./n.")
        self.assertEqual(by_key["advertise::v_n"].variants, ["ad"])
        self.assertEqual(by_key["advertise::v_n"].derived_forms, [{"word": "advertisement", "pos": "n."}])
        self.assertEqual(by_key["okay::adj_adv_n_v"].word, "okay")
        self.assertEqual(by_key["chopstick::n"].tts_text, "chopsticks")
        self.assertEqual(by_key["he::pron"].inflections, ["him", "his", "himself"])


if __name__ == "__main__":
    unittest.main()
