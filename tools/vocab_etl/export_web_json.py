"""Export gsat_vocab_seed.sqlite to a compact JSON bundle for Web/PWA offline loading."""
from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
OUT_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_web.json"


def _loads(raw: str | None, default):
    if not raw:
        return default
    try:
        return json.loads(raw)
    except json.JSONDecodeError:
        return default


def export_web_json(db_path: Path = DB_PATH, out_path: Path = OUT_PATH) -> dict:
    conn = sqlite3.connect(str(db_path))
    conn.row_factory = sqlite3.Row
    cur = conn.cursor()

    morpheme_by_id: dict[int, dict] = {}
    morphemes: list[dict] = []
    for row in cur.execute(
        "SELECT id, morpheme_key, type, canonical_form, variants_json, "
        "meaning_zh, meaning_en, origin, memory_tip, word_count "
        "FROM morphemes ORDER BY type, word_count DESC, canonical_form ASC"
    ):
        item = {
            "morpheme_key": row["morpheme_key"],
            "type": row["type"],
            "canonical_form": row["canonical_form"],
            "variants": _loads(row["variants_json"], []),
            "meaning_zh": row["meaning_zh"],
            "meaning_en": row["meaning_en"],
            "origin": row["origin"],
            "memory_tip": row["memory_tip"],
            "word_count": row["word_count"],
        }
        morpheme_by_id[row["id"]] = item
        morphemes.append(item)

    spans_by_word_id: dict[int, list[dict]] = {}
    for row in cur.execute(
        "SELECT word_id, morpheme_id, order_index, matched_surface, span_start, span_end "
        "FROM word_morphemes ORDER BY word_id, order_index ASC"
    ):
        m = morpheme_by_id.get(row["morpheme_id"])
        if not m:
            continue
        spans_by_word_id.setdefault(row["word_id"], []).append(
            {
                "morpheme_key": m["morpheme_key"],
                "type": m["type"],
                "canonical_form": m["canonical_form"],
                "meaning_zh": m["meaning_zh"],
                "matched_surface": row["matched_surface"],
                "order_index": row["order_index"],
                "span_start": row["span_start"],
                "span_end": row["span_end"],
            }
        )

    exams_by_word_key: dict[str, list[dict]] = {}
    try:
        for row in cur.execute(
            "SELECT word_key, exam_year, section, question_no, role, target_surface, "
            "stem_en, options_json, answer_label, explanation_zh "
            "FROM word_exam_questions ORDER BY exam_year DESC, question_no ASC"
        ):
            exams_by_word_key.setdefault(row["word_key"], []).append(
                {
                    "exam_year": row["exam_year"],
                    "section": row["section"],
                    "question_no": row["question_no"],
                    "role": row["role"],
                    "target_surface": row["target_surface"],
                    "stem_en": row["stem_en"],
                    "options": _loads(row["options_json"], []),
                    "answer_label": row["answer_label"],
                    "explanation_zh": row["explanation_zh"],
                }
            )
    except sqlite3.OperationalError:
        pass

    words: list[dict] = []
    for row in cur.execute(
        "SELECT id, word_key, raw_headword, word, pos, zh_meaning, en_definition, "
        "ipa, kk_phonetic, tts_text, gsat_level, appendix_category, variants_json, "
        "derived_forms_json, inflections_json, example_en, example_zh, root_breakdown, "
        "synonyms_json, notes, frequency_rank "
        "FROM words WHERE is_active = 1 ORDER BY gsat_level ASC, word_lower ASC"
    ):
        wid = row["id"]
        wkey = row["word_key"]
        entry = {
            "word_key": wkey,
            "raw_headword": row["raw_headword"],
            "word": row["word"],
            "pos": row["pos"],
            "zh_meaning": row["zh_meaning"],
            "gsat_level": row["gsat_level"],
            "frequency_rank": row["frequency_rank"],
        }
        # Omit null/empty fields to keep the web JSON compact.
        optional = {
            "en_definition": row["en_definition"],
            "appendix_category": row["appendix_category"],
            "ipa": row["ipa"],
            "kk_phonetic": row["kk_phonetic"],
            "tts_text": row["tts_text"],
            "example_en": row["example_en"],
            "example_zh": row["example_zh"],
            "root_breakdown": row["root_breakdown"],
            "notes": row["notes"],
        }
        for k, v in optional.items():
            if v is not None and v != "":
                entry[k] = v

        for list_k, col_k in (
            ("variants", "variants_json"),
            ("derived_forms", "derived_forms_json"),
            ("inflections", "inflections_json"),
            ("synonyms", "synonyms_json"),
        ):
            val = _loads(row[col_k], [])
            if val:
                entry[list_k] = val

        if wid in spans_by_word_id:
            entry["morphemes"] = spans_by_word_id[wid]
        if wkey in exams_by_word_key:
            entry["exam_questions"] = exams_by_word_key[wkey]

        words.append(entry)

    conn.close()
    payload = {"morphemes": morphemes, "words": words}
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(
        json.dumps(payload, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    return {
        "words": len(words),
        "morphemes": len(morphemes),
        "bytes": out_path.stat().st_size,
    }


if __name__ == "__main__":
    stats = export_web_json()
    print(json.dumps(stats, ensure_ascii=False))
