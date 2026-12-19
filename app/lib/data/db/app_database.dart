import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// 1. System metadata, seed pack hash, and attribution notice.
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// 2. Vocabulary content table (aligned 1:1 with docs/03-architecture-and-data.md).
class Words extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get wordKey => text().named('word_key').unique()();
  TextColumn get rawHeadword => text().named('raw_headword')();
  TextColumn get word => text()();
  TextColumn get wordLower => text().named('word_lower')();
  TextColumn get pos => text()();
  TextColumn get zhMeaning => text().named('zh_meaning')();
  TextColumn get enDefinition => text().named('en_definition').nullable()();
  TextColumn get ipa => text().nullable()();
  TextColumn get kkPhonetic => text().named('kk_phonetic').nullable()();
  TextColumn get ttsText => text().named('tts_text').nullable()();
  IntColumn get gsatLevel =>
      integer().named('gsat_level').withDefault(const Constant(0))();
  TextColumn get appendixCategory =>
      text().named('appendix_category').nullable()();
  TextColumn get variantsJson =>
      text().named('variants_json').withDefault(const Constant('[]'))();
  TextColumn get derivedFormsJson =>
      text().named('derived_forms_json').withDefault(const Constant('[]'))();
  TextColumn get inflectionsJson =>
      text().named('inflections_json').withDefault(const Constant('[]'))();
  TextColumn get exampleEn => text().named('example_en').nullable()();
  TextColumn get exampleZh => text().named('example_zh').nullable()();
  TextColumn get rootBreakdown => text().named('root_breakdown').nullable()();
  TextColumn get synonymsJson =>
      text().named('synonyms_json').withDefault(const Constant('[]'))();
  TextColumn get notes => text().nullable()();
  TextColumn get audioUrl => text().named('audio_url').nullable()();
  IntColumn get frequencyRank =>
      integer().named('frequency_rank').withDefault(const Constant(99999))();
  TextColumn get source =>
      text().withDefault(const Constant('bundled'))();
  IntColumn get isActive =>
      integer().named('is_active').withDefault(const Constant(1))();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
}

/// 3. Morpheme master table (prefix / root / suffix).
class Morphemes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get morphemeKey => text().named('morpheme_key').unique()();
  TextColumn get type => text()();
  TextColumn get canonicalForm => text().named('canonical_form')();
  TextColumn get variantsJson =>
      text().named('variants_json').withDefault(const Constant('[]'))();
  TextColumn get meaningZh => text().named('meaning_zh')();
  TextColumn get meaningEn => text().named('meaning_en').nullable()();
  TextColumn get origin => text().nullable()();
  TextColumn get memoryTip => text().named('memory_tip').nullable()();
  IntColumn get wordCount =>
      integer().named('word_count').withDefault(const Constant(0))();
}

/// 4. Word-to-morpheme join table with exact highlight spans.
class WordMorphemes extends Table {
  IntColumn get wordId =>
      integer().named('word_id').references(Words, #id, onDelete: KeyAction.cascade)();
  IntColumn get morphemeId => integer()
      .named('morpheme_id')
      .references(Morphemes, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer().named('order_index')();
  TextColumn get matchedSurface => text().named('matched_surface')();
  IntColumn get spanStart => integer().named('span_start').nullable()();
  IntColumn get spanEnd => integer().named('span_end').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {wordId, morphemeId, orderIndex};
}

/// 5. User progress decoupled by stable [wordKey] (never bound to words.id FK).
/// fsrs_state == 0 is the App unreviewed sentinel; stability & difficulty are nullable.
class UserWordProgress extends Table {
  TextColumn get wordKey => text().named('word_key')();
  TextColumn get status => text().withDefault(const Constant('new'))();
  IntColumn get isStarred =>
      integer().named('is_starred').withDefault(const Constant(0))();
  IntColumn get knownCount =>
      integer().named('known_count').withDefault(const Constant(0))();
  IntColumn get unknownCount =>
      integer().named('unknown_count').withDefault(const Constant(0))();
  IntColumn get consecutiveKnown =>
      integer().named('consecutive_known').withDefault(const Constant(0))();
  IntColumn get fsrsState =>
      integer().named('fsrs_state').withDefault(const Constant(0))();
  IntColumn get fsrsStep => integer().named('fsrs_step').nullable()();
  RealColumn get stability => real().nullable()();
  RealColumn get difficulty => real().nullable()();
  IntColumn get elapsedDays =>
      integer().named('elapsed_days').withDefault(const Constant(0))();
  IntColumn get scheduledDays =>
      integer().named('scheduled_days').withDefault(const Constant(0))();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
  IntColumn get dueAt => integer().named('due_at').nullable()();
  IntColumn get lastReviewedAt =>
      integer().named('last_reviewed_at').nullable()();
  IntColumn get learnedAt => integer().named('learned_at').nullable()();
  IntColumn get starredAt => integer().named('starred_at').nullable()();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {wordKey};
}

/// 6. Study sessions summary table.
class StudySessions extends Table {
  TextColumn get id => text()();
  TextColumn get deckType => text().named('deck_type')();
  TextColumn get deckFilterJson =>
      text().named('deck_filter_json').withDefault(const Constant('{}'))();
  IntColumn get startedAt => integer().named('started_at')();
  IntColumn get endedAt => integer().named('ended_at').nullable()();
  IntColumn get totalCards =>
      integer().named('total_cards').withDefault(const Constant(0))();
  IntColumn get knownSwipes =>
      integer().named('known_swipes').withDefault(const Constant(0))();
  IntColumn get unknownSwipes =>
      integer().named('unknown_swipes').withDefault(const Constant(0))();
  IntColumn get requeuedMastered =>
      integer().named('requeued_mastered').withDefault(const Constant(0))();
  IntColumn get durationMs =>
      integer().named('duration_ms').withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// 7. Immutable review logs supporting atomic Undo and 7-day / streak analytics.
class ReviewLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionId => text()
      .named('session_id')
      .references(StudySessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get wordKey => text().named('word_key')();
  TextColumn get action => text()();
  IntColumn get fsrsRating => integer().named('fsrs_rating')();
  IntColumn get isRequeueAttempt =>
      integer().named('is_requeue_attempt').withDefault(const Constant(0))();
  IntColumn get responseTimeMs =>
      integer().named('response_time_ms').nullable()();
  TextColumn get prevProgressSnapshotJson =>
      text().named('prev_progress_snapshot_json').nullable()();
  IntColumn get reviewedAt => integer().named('reviewed_at')();
}

/// 8. Official CEEC GSAT past exam questions linked to [wordKey].
class WordExamQuestions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get wordKey => text().named('word_key')();
  IntColumn get examYear => integer().named('exam_year')();
  TextColumn get section => text()();
  IntColumn get questionNo => integer().named('question_no')();
  TextColumn get role => text().withDefault(const Constant('answer'))();
  TextColumn get targetSurface => text().named('target_surface')();
  TextColumn get stemEn => text().named('stem_en')();
  TextColumn get optionsJson => text().named('options_json')();
  TextColumn get answerLabel => text().named('answer_label')();
  TextColumn get explanationZh =>
      text().named('explanation_zh').withDefault(const Constant(''))();
}

/// 9. User-created custom vocabulary lists (MVP).
class WordLists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get createdAt => integer().named('created_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// 10. Many-to-many join table between [WordLists] and official words by [wordKey].
class WordListItems extends Table {
  TextColumn get listId => text()
      .named('list_id')
      .references(WordLists, #id, onDelete: KeyAction.cascade)();
  TextColumn get wordKey => text().named('word_key')();
  IntColumn get addedAt => integer().named('added_at')();

  @override
  Set<Column<Object>> get primaryKey => {listId, wordKey};
}

@DriftDatabase(
  tables: <Type>[
    AppMeta,
    Words,
    Morphemes,
    WordMorphemes,
    UserWordProgress,
    StudySessions,
    ReviewLogs,
    WordExamQuestions,
    WordLists,
    WordListItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createFtsAndIndexes();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(wordLists);
            await m.createTable(wordListItems);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_word_list_items_list ON word_list_items(list_id, added_at DESC);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_word_list_items_word ON word_list_items(word_key);',
            );
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
          await customStatement('PRAGMA journal_mode = WAL;');
          await customStatement('PRAGMA synchronous = NORMAL;');
          // Defensive ensure for seed DBs created externally at schema v1.
          await customStatement('''
            CREATE TABLE IF NOT EXISTS word_lists (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              created_at INTEGER NOT NULL
            );
          ''');
          await customStatement('''
            CREATE TABLE IF NOT EXISTS word_list_items (
              list_id TEXT NOT NULL REFERENCES word_lists(id) ON DELETE CASCADE,
              word_key TEXT NOT NULL,
              added_at INTEGER NOT NULL,
              PRIMARY KEY (list_id, word_key)
            );
          ''');
        },
      );

  /// Creates the FTS5 virtual table, synchronization triggers, and performance indexes
  /// specified in docs/03-architecture-and-data.md.
  Future<void> _createFtsAndIndexes() async {
    await customStatement('''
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
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS words_ai AFTER INSERT ON words BEGIN
        INSERT INTO words_fts(
          rowid, word, raw_headword, variants_json, derived_forms_json,
          inflections_json, zh_meaning, root_breakdown
        ) VALUES (
          new.id, new.word, new.raw_headword, new.variants_json, new.derived_forms_json,
          new.inflections_json, new.zh_meaning, new.root_breakdown
        );
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS words_ad AFTER DELETE ON words BEGIN
        INSERT INTO words_fts(
          words_fts, rowid, word, raw_headword, variants_json, derived_forms_json,
          inflections_json, zh_meaning, root_breakdown
        ) VALUES (
          'delete', old.id, old.word, old.raw_headword, old.variants_json, old.derived_forms_json,
          old.inflections_json, old.zh_meaning, old.root_breakdown
        );
      END;
    ''');

    await customStatement('''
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
    ''');

    const indexStatements = <String>[
      'CREATE INDEX IF NOT EXISTS idx_words_level_active_freq ON words(is_active, gsat_level, frequency_rank, word_lower);',
      'CREATE INDEX IF NOT EXISTS idx_words_appendix ON words(is_active, appendix_category, word_lower) WHERE appendix_category IS NOT NULL;',
      'CREATE INDEX IF NOT EXISTS idx_words_word_lower ON words(word_lower);',
      'CREATE INDEX IF NOT EXISTS idx_morphemes_type_count ON morphemes(type, word_count DESC, canonical_form);',
      'CREATE INDEX IF NOT EXISTS idx_word_morphemes_morpheme ON word_morphemes(morpheme_id, word_id);',
      'CREATE INDEX IF NOT EXISTS idx_progress_status_due ON user_word_progress(status, due_at);',
      'CREATE INDEX IF NOT EXISTS idx_progress_starred ON user_word_progress(is_starred, starred_at DESC) WHERE is_starred = 1;',
      "CREATE INDEX IF NOT EXISTS idx_progress_learned_refresh ON user_word_progress(status, last_reviewed_at ASC) WHERE status = 'learned';",
      'CREATE INDEX IF NOT EXISTS idx_review_logs_session ON review_logs(session_id, id DESC);',
      'CREATE INDEX IF NOT EXISTS idx_review_logs_word_time ON review_logs(word_key, reviewed_at DESC);',
      'CREATE INDEX IF NOT EXISTS idx_review_logs_time ON review_logs(reviewed_at DESC);',
      'CREATE INDEX IF NOT EXISTS idx_sessions_started ON study_sessions(started_at DESC);',
      'CREATE INDEX IF NOT EXISTS idx_word_list_items_list ON word_list_items(list_id, added_at DESC);',
      'CREATE INDEX IF NOT EXISTS idx_word_list_items_word ON word_list_items(word_key);',
    ];

    for (final sql in indexStatements) {
      await customStatement(sql);
    }
  }

  /// Zero-data-loss ATTACH sync from a bundled or updated SQLite seed database.
  /// Updates content tables (`words`, `morphemes`, `word_morphemes`, `words_fts`)
  /// while leaving `user_word_progress`, `study_sessions`, and `review_logs` untouched.
  Future<void> syncFromSeedDatabase(String seedFilePath, String packHash) async {
    final escapedPath = seedFilePath.replaceAll("'", "''");
    await customStatement("ATTACH DATABASE '$escapedPath' AS seed;");
    try {
      await transaction(() async {
        await customStatement('''
          INSERT INTO words (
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
            notes, audio_url, frequency_rank, 'bundled', is_active,
            created_at, updated_at
          FROM seed.words
          WHERE true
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
          WHERE words.source != 'user_custom';
        ''');

        await customStatement('''
          UPDATE words
          SET is_active = 0
          WHERE source = 'bundled'
            AND word_key NOT IN (SELECT word_key FROM seed.words);
        ''');

        await customStatement('''
          INSERT INTO morphemes (
            morpheme_key, type, canonical_form, variants_json,
            meaning_zh, meaning_en, origin, memory_tip, word_count
          )
          SELECT
            morpheme_key, type, canonical_form, variants_json,
            meaning_zh, meaning_en, origin, memory_tip, word_count
          FROM seed.morphemes
          WHERE true
          ON CONFLICT(morpheme_key) DO UPDATE SET
            type = excluded.type,
            canonical_form = excluded.canonical_form,
            variants_json = excluded.variants_json,
            meaning_zh = excluded.meaning_zh,
            meaning_en = excluded.meaning_en,
            origin = excluded.origin,
            memory_tip = excluded.memory_tip,
            word_count = excluded.word_count;
        ''');

        // Re-map word_morphemes by stable natural keys (never raw autoincrement IDs).
        await customStatement('''
          DELETE FROM word_morphemes
          WHERE word_id IN (SELECT id FROM words WHERE source = 'bundled');
        ''');

        await customStatement('''
          INSERT OR REPLACE INTO word_morphemes
            (word_id, morpheme_id, order_index, matched_surface, span_start, span_end)
          SELECT mw.id, mm.id, swm.order_index, swm.matched_surface, swm.span_start, swm.span_end
          FROM seed.word_morphemes swm
          JOIN seed.words sw ON sw.id = swm.word_id
          JOIN main.words mw ON mw.word_key = sw.word_key
          JOIN seed.morphemes sm ON sm.id = swm.morpheme_id
          JOIN main.morphemes mm ON mm.morpheme_key = sm.morpheme_key;
        ''');

        await customStatement('''
          UPDATE morphemes
          SET word_count = (
            SELECT COUNT(DISTINCT wm.word_id)
            FROM word_morphemes wm
            JOIN words w ON w.id = wm.word_id
            WHERE wm.morpheme_id = morphemes.id AND w.is_active = 1
          );
        ''');

        await customStatement("INSERT INTO words_fts(words_fts) VALUES('rebuild');");

        final nowMs = DateTime.now().millisecondsSinceEpoch;
        await customStatement(
          'INSERT INTO app_meta (key, value, updated_at) VALUES (?, ?, ?) '
          'ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at;',
          <Object?>['vocab_pack_hash', packHash, nowMs],
        );
      });
    } finally {
      await customStatement('DETACH DATABASE seed;');
    }
  }

  /// Full-text search across word, raw headword, variants, derived forms,
  /// inflections, Chinese meaning, and root breakdown.
  Future<List<QueryRow>> searchWordsFts(String query, {int limit = 50}) async {
    final tokens = query
        .trim()
        .split(RegExp(r'\s+'))
        .map((t) => t.replaceAll('"', '').trim())
        .where((t) => t.isNotEmpty)
        .map((t) => '"$t"*')
        .toList();
    if (tokens.isEmpty) return const <QueryRow>[];
    final matchExpr = tokens.join(' ');
    return customSelect(
      '''
      SELECT w.*
      FROM words w
      JOIN words_fts fts ON fts.rowid = w.id
      WHERE w.is_active = 1 AND words_fts MATCH ?
      ORDER BY bm25(words_fts), w.frequency_rank ASC
      LIMIT ?;
      ''',
      variables: <Variable<Object>>[
        Variable.withString(matchExpr),
        Variable.withInt(limit),
      ],
    ).get();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'app_main.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
