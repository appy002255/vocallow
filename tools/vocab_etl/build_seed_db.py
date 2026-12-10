#!/usr/bin/env python3
"""SQLite Pre-Populated Seed Database Builder & Lossless ATTACH Sync for GXTRO Vocallow.

Implements the exact SQLite DDL, indexes, FTS5 virtual table + triggers, and lossless
ATTACH DATABASE upgrade routine specified in `docs/03-architecture-and-data.md`.

Usage:
  python build_seed_db.py \
    --in data/enriched/ceec_111_enriched.json \
    --db data/output/gsat_vocab_seed.sqlite \
    --manifest data/output/seed_manifest.json
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sqlite3
import time
from pathlib import Path
from typing import Any, Sequence

try:
    from parse_ceec_pdf import CEEC_ATTRIBUTION, VALID_APPENDIX_CATEGORIES, normalize_word_lower
except ImportError:  # pragma: no cover
    from tools.vocab_etl.parse_ceec_pdf import (
        CEEC_ATTRIBUTION,
        VALID_APPENDIX_CATEGORIES,
        normalize_word_lower,
    )

SCHEMA_VERSION = "1"

# Exact DDL aligned with docs/03-architecture-and-data.md §2.2
SCHEMA_DDL = """
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;

CREATE TABLE IF NOT EXISTS app_meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS words (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  word_key TEXT NOT NULL UNIQUE,
  raw_headword TEXT NOT NULL,
  word TEXT NOT NULL,
  word_lower TEXT NOT NULL,
  pos TEXT NOT NULL,
  zh_meaning TEXT NOT NULL,
  en_definition TEXT,
  ipa TEXT,
  kk_phonetic TEXT,
  tts_text TEXT,
  gsat_level INTEGER NOT NULL DEFAULT 0 CHECK (gsat_level BETWEEN 0 AND 6),
  appendix_category TEXT CHECK (
    appendix_category IS NULL OR appendix_category IN (
      'numbers', 'weekdays', 'months', 'seasons',
      'countries_regions', 'continents', 'oceans', 'religions', 'pos_terms'
    )
  ),
  variants_json TEXT NOT NULL DEFAULT '[]',
  derived_forms_json TEXT NOT NULL DEFAULT '[]',
  inflections_json TEXT NOT NULL DEFAULT '[]',
  example_en TEXT,
  example_zh TEXT,
  root_breakdown TEXT,
  synonyms_json TEXT NOT NULL DEFAULT '[]',
  notes TEXT,
  audio_url TEXT,
  frequency_rank INTEGER NOT NULL DEFAULT 99999,
  source TEXT NOT NULL DEFAULT 'bundled' CHECK (source IN ('bundled', 'user_import', 'user_custom')),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS morphemes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  morpheme_key TEXT NOT NULL UNIQUE,
  type TEXT NOT NULL CHECK (type IN ('prefix', 'root', 'suffix')),
  canonical_form TEXT NOT NULL,
  variants_json TEXT NOT NULL DEFAULT '[]',
  meaning_zh TEXT NOT NULL,
  meaning_en TEXT,
  origin TEXT,
  memory_tip TEXT,
  word_count INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS word_morphemes (
  word_id INTEGER NOT NULL,
  morpheme_id INTEGER NOT NULL,
  order_index INTEGER NOT NULL,
  matched_surface TEXT NOT NULL,
  span_start INTEGER,
  span_end INTEGER,
  PRIMARY KEY (word_id, morpheme_id, order_index),
  FOREIGN KEY (word_id) REFERENCES words(id) ON DELETE CASCADE,
  FOREIGN KEY (morpheme_id) REFERENCES morphemes(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS word_exam_questions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  word_key TEXT NOT NULL REFERENCES words(word_key) ON DELETE CASCADE,
  exam_year INTEGER NOT NULL,
  section TEXT NOT NULL,
  question_no INTEGER NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('answer', 'option', 'stem')),
  target_surface TEXT NOT NULL,
  stem_en TEXT NOT NULL,
  options_json TEXT NOT NULL,
  answer_label TEXT NOT NULL,
  explanation_zh TEXT NOT NULL DEFAULT '',
  UNIQUE(word_key, exam_year, section, question_no)
);

CREATE INDEX IF NOT EXISTS idx_word_exam_word_key ON word_exam_questions(word_key, exam_year DESC);

CREATE TABLE IF NOT EXISTS user_word_progress (
  word_key TEXT PRIMARY KEY,
  status TEXT NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'learning', 'learned')),
  is_starred INTEGER NOT NULL DEFAULT 0 CHECK (is_starred IN (0, 1)),
  known_count INTEGER NOT NULL DEFAULT 0,
  unknown_count INTEGER NOT NULL DEFAULT 0,
  consecutive_known INTEGER NOT NULL DEFAULT 0,
  fsrs_state INTEGER NOT NULL DEFAULT 0 CHECK (fsrs_state BETWEEN 0 AND 3),
  fsrs_step INTEGER,
  stability REAL,
  difficulty REAL,
  elapsed_days INTEGER NOT NULL DEFAULT 0,
  scheduled_days INTEGER NOT NULL DEFAULT 0,
  reps INTEGER NOT NULL DEFAULT 0,
  lapses INTEGER NOT NULL DEFAULT 0,
  due_at INTEGER,
  last_reviewed_at INTEGER,
  learned_at INTEGER,
  starred_at INTEGER,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS study_sessions (
  id TEXT PRIMARY KEY,
  deck_type TEXT NOT NULL CHECK (
    deck_type IN (
      'daily_mix', 'gsat_level', 'morpheme', 'starred',
      'learned_review', 'appendix', 'custom_filter'
    )
  ),
  deck_filter_json TEXT NOT NULL DEFAULT '{}',
  started_at INTEGER NOT NULL,
  ended_at INTEGER,
  total_cards INTEGER NOT NULL DEFAULT 0,
  known_swipes INTEGER NOT NULL DEFAULT 0,
  unknown_swipes INTEGER NOT NULL DEFAULT 0,
  requeued_mastered INTEGER NOT NULL DEFAULT 0,
  duration_ms INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS review_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL,
  word_key TEXT NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('swipe_right_known', 'swipe_left_unknown', 'mark_learned_manual')),
  fsrs_rating INTEGER NOT NULL CHECK (fsrs_rating BETWEEN 1 AND 4),
  is_requeue_attempt INTEGER NOT NULL DEFAULT 0 CHECK (is_requeue_attempt IN (0, 1)),
  response_time_ms INTEGER,
  prev_progress_snapshot_json TEXT,
  reviewed_at INTEGER NOT NULL,
  FOREIGN KEY (session_id) REFERENCES study_sessions(id) ON DELETE CASCADE
);

CREATE VIRTUAL TABLE IF NOT EXISTS words_fts USING fts5(
  word,
  raw_headword,
  variants_json,
  derived_forms_json,
  inflections_json,
  zh_meaning,
  root_breakdown,
  content='words',
  content_rowid='id',
  tokenize='unicode61 remove_diacritics 1'
);

CREATE TRIGGER IF NOT EXISTS words_ai AFTER INSERT ON words BEGIN
  INSERT INTO words_fts(
    rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    new.id, new.word, new.raw_headword, new.variants_json, new.derived_forms_json,
    new.inflections_json, new.zh_meaning, new.root_breakdown
  );
END;

CREATE TRIGGER IF NOT EXISTS words_ad AFTER DELETE ON words BEGIN
  INSERT INTO words_fts(
    words_fts, rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    'delete', old.id, old.word, old.raw_headword, old.variants_json, old.derived_forms_json,
    old.inflections_json, old.zh_meaning, old.root_breakdown
  );
END;

CREATE TRIGGER IF NOT EXISTS words_au AFTER UPDATE ON words BEGIN
  INSERT INTO words_fts(
    words_fts, rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    'delete', old.id, old.word, old.raw_headword, old.variants_json, old.derived_forms_json,
    old.inflections_json, old.zh_meaning, old.root_breakdown
  );
  INSERT INTO words_fts(
    rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    new.id, new.word, new.raw_headword, new.variants_json, new.derived_forms_json,
    new.inflections_json, new.zh_meaning, new.root_breakdown
  );
END;

CREATE INDEX IF NOT EXISTS idx_words_level_active_freq
  ON words(is_active, gsat_level, frequency_rank, word_lower);

CREATE INDEX IF NOT EXISTS idx_words_appendix
  ON words(is_active, appendix_category, word_lower)
  WHERE appendix_category IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_words_word_lower
  ON words(word_lower);

CREATE INDEX IF NOT EXISTS idx_morphemes_type_count
  ON morphemes(type, word_count DESC, canonical_form);

CREATE INDEX IF NOT EXISTS idx_word_morphemes_morpheme
  ON word_morphemes(morpheme_id, word_id);

CREATE INDEX IF NOT EXISTS idx_progress_status_due
  ON user_word_progress(status, due_at);

CREATE INDEX IF NOT EXISTS idx_progress_starred
  ON user_word_progress(is_starred, starred_at DESC)
  WHERE is_starred = 1;

CREATE INDEX IF NOT EXISTS idx_progress_learned_refresh
  ON user_word_progress(status, last_reviewed_at ASC)
  WHERE status = 'learned';

CREATE INDEX IF NOT EXISTS idx_review_logs_session
  ON review_logs(session_id, id DESC);

CREATE INDEX IF NOT EXISTS idx_review_logs_word_time
  ON review_logs(word_key, reviewed_at DESC);

CREATE INDEX IF NOT EXISTS idx_review_logs_time
  ON review_logs(reviewed_at DESC);

CREATE INDEX IF NOT EXISTS idx_sessions_started
  ON study_sessions(started_at DESC);
"""


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def build_seed_database(
    enriched_payload: dict[str, Any],
    db_path: Path,
    manifest_path: Path | None = None,
) -> dict[str, Any]:
    """Compile an enriched vocabulary JSON payload into a pre-populated SQLite seed DB."""
    db_path.parent.mkdir(parents=True, exist_ok=True)
    if db_path.exists():
        db_path.unlink()

    now_ms = int(time.time() * 1000)
    conn = sqlite3.connect(str(db_path))
    try:
        conn.executescript(SCHEMA_DDL)

        # 1. Insert morphemes
        morpheme_glossary = enriched_payload.get("morpheme_glossary", [])
        morpheme_id_by_key: dict[str, int] = {}
        with conn:
            for m in morpheme_glossary:
                cur = conn.execute(
                    """
                    INSERT INTO morphemes (
                      morpheme_key, type, canonical_form, variants_json,
                      meaning_zh, meaning_en, origin, memory_tip, word_count
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)
                    """,
                    (
                        m["morpheme_key"],
                        m["type"],
                        m["canonical_form"],
                        json.dumps(m.get("variants", []), ensure_ascii=False),
                        m["meaning_zh"],
                        m.get("meaning_en"),
                        m.get("origin"),
                        m.get("memory_tip"),
                    ),
                )
                assert cur.lastrowid is not None
                morpheme_id_by_key[m["morpheme_key"]] = int(cur.lastrowid)

            # 2. Insert words & word_morphemes
            words = enriched_payload.get("words", [])
            for w in words:
                word_text = w["word"]
                word_lower = w.get("word_lower") or normalize_word_lower(word_text)
                cur = conn.execute(
                    """
                    INSERT INTO words (
                      word_key, raw_headword, word, word_lower, pos, zh_meaning,
                      en_definition, ipa, kk_phonetic, tts_text, gsat_level, appendix_category,
                      variants_json, derived_forms_json, inflections_json,
                      example_en, example_zh, root_breakdown, synonyms_json,
                      notes, audio_url, frequency_rank, source, is_active,
                      created_at, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?)
                    """,
                    (
                        w["word_key"],
                        w.get("raw_headword") or word_text,
                        word_text,
                        word_lower,
                        w["pos"],
                        w.get("zh_meaning") or "",
                        w.get("en_definition"),
                        w.get("ipa"),
                        w.get("kk_phonetic"),
                        w.get("tts_text"),
                        int(w.get("gsat_level", 0)),
                        w.get("appendix_category"),
                        json.dumps(w.get("variants", []), ensure_ascii=False),
                        json.dumps(w.get("derived_forms", []), ensure_ascii=False),
                        json.dumps(w.get("inflections", []), ensure_ascii=False),
                        w.get("example_en"),
                        w.get("example_zh"),
                        w.get("root_breakdown"),
                        json.dumps(w.get("synonyms", []), ensure_ascii=False),
                        w.get("notes"),
                        w.get("audio_url"),
                        int(w.get("frequency_rank", 99999)),
                        w.get("source", "bundled"),
                        now_ms,
                        now_ms,
                    ),
                )
                assert cur.lastrowid is not None
                word_id = int(cur.lastrowid)

                for span in w.get("morpheme_spans", []):
                    m_key = span["morpheme_key"]
                    m_id = morpheme_id_by_key.get(m_key)
                    if m_id is None:
                        continue
                    conn.execute(
                        """
                        INSERT OR REPLACE INTO word_morphemes (
                          word_id, morpheme_id, order_index, matched_surface, span_start, span_end
                        ) VALUES (?, ?, ?, ?, ?, ?)
                        """,
                        (
                            word_id,
                            m_id,
                            int(span["order_index"]),
                            span["matched_surface"],
                            span.get("span_start"),
                            span.get("span_end"),
                        ),
                    )

            # 3. Recompute cached morphemes.word_count
            conn.execute(
                """
                UPDATE morphemes
                SET word_count = (
                  SELECT COUNT(DISTINCT wm.word_id)
                  FROM word_morphemes wm
                  JOIN words w ON w.id = wm.word_id
                  WHERE wm.morpheme_id = morphemes.id AND w.is_active = 1
                )
                """
            )

            # 4. Rebuild FTS5 index to guarantee 100% consistency
            conn.execute("INSERT INTO words_fts(words_fts) VALUES('rebuild');")

            # 5. Populate app_meta
            deck_meta = enriched_payload.get("deck_meta", {})
            meta_rows = [
                ("schema_version", SCHEMA_VERSION),
                ("vocab_pack_id", str(deck_meta.get("pack_id", "ceec-gsat-111-core"))),
                ("vocab_pack_version", str(deck_meta.get("version", "1.0.0"))),
                ("source_attribution", str(deck_meta.get("source_attribution", CEEC_ATTRIBUTION))),
                ("built_at_ms", str(now_ms)),
            ]
            for k, v in meta_rows:
                conn.execute(
                    "INSERT OR REPLACE INTO app_meta(key, value, updated_at) VALUES (?, ?, ?)",
                    (k, v, now_ms),
                )

        # Compact and switch journal mode to DELETE for clean read-only asset bundling
        conn.execute("PRAGMA wal_checkpoint(TRUNCATE);")
        conn.execute("PRAGMA journal_mode = DELETE;")
        conn.execute("VACUUM;")
    finally:
        conn.close()

    digest = sha256_file(db_path)

    # Record vocab_pack_hash into manifest
    words = enriched_payload.get("words", [])
    by_level = {str(lv): sum(1 for w in words if w.get("gsat_level") == lv and not w.get("appendix_category")) for lv in range(1, 7)}
    by_appendix = {cat: sum(1 for w in words if w.get("appendix_category") == cat) for cat in VALID_APPENDIX_CATEGORIES}
    manifest = {
        "schema_version": int(SCHEMA_VERSION),
        "pack_id": enriched_payload.get("deck_meta", {}).get("pack_id", "ceec-gsat-111-core"),
        "version": enriched_payload.get("deck_meta", {}).get("version", "1.0.0"),
        "source_attribution": enriched_payload.get("deck_meta", {}).get("source_attribution", CEEC_ATTRIBUTION),
        "sqlite_file": db_path.name,
        "sha256": digest,
        "size_bytes": db_path.stat().st_size,
        "stats": {
            "total_words": len(words),
            "core_words": sum(by_level.values()),
            "appendix_words": sum(by_appendix.values()),
            "by_level": by_level,
            "by_appendix": by_appendix,
            "morphemes": len(enriched_payload.get("morpheme_glossary", [])),
        },
    }
    if manifest_path:
        manifest_path.parent.mkdir(parents=True, exist_ok=True)
        manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")

    return manifest


def sync_seed_into_app_db(app_db_path: Path, seed_db_path: Path) -> None:
    """Lossless ATTACH DATABASE sync from a new seed SQLite into an existing user app DB.

    Mirrors the exact production Dart/Drift sync routine in `docs/03-architecture-and-data.md` §1.5:
      1. Upsert `words` by stable `word_key` (preserving `user_custom` words; soft-hiding removed bundled words)
      2. Upsert `morphemes` by stable `morpheme_key`
      3. Remap `word_morphemes` by joining `word_key` & `morpheme_key` (NEVER copying seed autoincrement IDs)
      4. Recompute `morphemes.word_count` and run `INSERT INTO words_fts(words_fts) VALUES('rebuild');`
      5. Never touch `user_word_progress`, `study_sessions`, or `review_logs`
    """
    now_ms = int(time.time() * 1000)
    seed_hash = sha256_file(seed_db_path)

    conn = sqlite3.connect(str(app_db_path))
    try:
        conn.execute("PRAGMA foreign_keys = ON;")
        conn.execute("ATTACH DATABASE ? AS seed;", (str(seed_db_path),))
        with conn:
            # 1. Soft-hide bundled words no longer present in the new seed
            conn.execute(
                """
                UPDATE main.words
                SET is_active = 0, updated_at = ?
                WHERE source = 'bundled'
                  AND word_key NOT IN (SELECT word_key FROM seed.words)
                """,
                (now_ms,),
            )

            # 2. Upsert words by stable word_key
            conn.execute(
                """
                INSERT INTO main.words (
                  word_key, raw_headword, word, word_lower, pos, zh_meaning,
                  ipa, kk_phonetic, tts_text, gsat_level, appendix_category,
                  variants_json, derived_forms_json, inflections_json,
                  example_en, example_zh, root_breakdown, synonyms_json,
                  notes, audio_url, frequency_rank, source, is_active,
                  created_at, updated_at
                )
                SELECT
                  word_key, raw_headword, word, word_lower, pos, zh_meaning,
                  ipa, kk_phonetic, tts_text, gsat_level, appendix_category,
                  variants_json, derived_forms_json, inflections_json,
                  example_en, example_zh, root_breakdown, synonyms_json,
                  notes, audio_url, frequency_rank, source, is_active,
                  created_at, ?
                FROM seed.words
                WHERE 1 = 1
                ON CONFLICT(word_key) DO UPDATE SET
                  raw_headword = excluded.raw_headword,
                  word = excluded.word,
                  word_lower = excluded.word_lower,
                  pos = excluded.pos,
                  zh_meaning = excluded.zh_meaning,
                  ipa = excluded.ipa,
                  kk_phonetic = excluded.kk_phonetic,
                  tts_text = excluded.tts_text,
                  gsat_level = excluded.gsat_level,
                  appendix_category = excluded.appendix_category,
                  variants_json = excluded.variants_json,
                  derived_forms_json = excluded.derived_forms_json,
                  inflections_json = excluded.inflections_json,
                  example_en = excluded.example_en,
                  example_zh = excluded.example_zh,
                  root_breakdown = excluded.root_breakdown,
                  synonyms_json = excluded.synonyms_json,
                  notes = excluded.notes,
                  audio_url = excluded.audio_url,
                  frequency_rank = excluded.frequency_rank,
                  is_active = excluded.is_active,
                  updated_at = excluded.updated_at
                WHERE words.source != 'user_custom'
                """,
                (now_ms,),
            )

            # 3. Upsert morphemes by stable morpheme_key
            conn.execute(
                """
                INSERT INTO main.morphemes (
                  morpheme_key, type, canonical_form, variants_json,
                  meaning_zh, meaning_en, origin, memory_tip, word_count
                )
                SELECT
                  morpheme_key, type, canonical_form, variants_json,
                  meaning_zh, meaning_en, origin, memory_tip, 0
                FROM seed.morphemes
                WHERE 1 = 1
                ON CONFLICT(morpheme_key) DO UPDATE SET
                  type = excluded.type,
                  canonical_form = excluded.canonical_form,
                  variants_json = excluded.variants_json,
                  meaning_zh = excluded.meaning_zh,
                  meaning_en = excluded.meaning_en,
                  origin = excluded.origin,
                  memory_tip = excluded.memory_tip
                """
            )

            # 4. Remap word_morphemes safely via word_key + morpheme_key (never copy seed IDs!)
            conn.execute(
                """
                DELETE FROM main.word_morphemes
                WHERE word_id IN (SELECT id FROM main.words WHERE source = 'bundled')
                """
            )
            conn.execute(
                """
                INSERT OR REPLACE INTO main.word_morphemes
                  (word_id, morpheme_id, order_index, matched_surface, span_start, span_end)
                SELECT mw.id, mm.id, swm.order_index, swm.matched_surface, swm.span_start, swm.span_end
                FROM seed.word_morphemes swm
                JOIN seed.words sw ON sw.id = swm.word_id
                JOIN main.words mw ON mw.word_key = sw.word_key
                JOIN seed.morphemes sm ON sm.id = swm.morpheme_id
                JOIN main.morphemes mm ON mm.morpheme_key = sm.morpheme_key
                """
            )

            # 5. Recompute cached word_count
            conn.execute(
                """
                UPDATE main.morphemes
                SET word_count = (
                  SELECT COUNT(DISTINCT wm.word_id)
                  FROM main.word_morphemes wm
                  JOIN main.words w ON w.id = wm.word_id
                  WHERE wm.morpheme_id = main.morphemes.id AND w.is_active = 1
                )
                """
            )

            # 6. Rebuild FTS5 index
            conn.execute("INSERT INTO main.words_fts(words_fts) VALUES('rebuild');")

            # 7. Update vocab_pack_hash metadata
            conn.execute(
                "INSERT OR REPLACE INTO main.app_meta(key, value, updated_at) VALUES ('vocab_pack_hash', ?, ?)",
                (seed_hash, now_ms),
            )
        conn.execute("DETACH DATABASE seed;")
    finally:
        conn.close()


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Build pre-populated gsat_vocab_seed.sqlite.")
    parser.add_argument("--in", dest="in_path", required=True, type=Path, help="Input enriched JSON")
    parser.add_argument("--db", required=True, type=Path, help="Output SQLite file path")
    parser.add_argument("--manifest", type=Path, default=None, help="Output seed_manifest.json path")
    args = parser.parse_args(argv)

    enriched_payload = json.loads(args.in_path.read_text(encoding="utf-8"))
    manifest = build_seed_database(enriched_payload, args.db, args.manifest)
    print(
        f"[build_seed_db] built={args.db} size={manifest['size_bytes']}B "
        f"words={manifest['stats']['total_words']} morphemes={manifest['stats']['morphemes']} "
        f"sha256={manifest['sha256'][:12]}..."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
