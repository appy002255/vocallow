import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/vocab_models.dart';
import 'app_database.dart';

/// Offline SQLite repository that bootstraps `assets/db/gsat_vocab_seed.sqlite`
/// into the app documents directory and persists user FSRS progress & bookmarks.
class VocabRepository {
  VocabRepository._(this._db);

  final AppDatabase _db;

  static const String _seedAssetPath = 'assets/db/gsat_vocab_seed.sqlite';
  static const String _mainDbFileName = 'vocallow_main.sqlite';
  static const String _seedSigFileName = 'vocallow_seed_sig.txt';
  static const String _dailyStatsFileName = 'vocallow_daily_stats.json';
  static const String _morphemeAnchorsFileName = 'vocallow_morpheme_anchors.json';
  static const String _examProgressFileName = 'vocallow_exam_progress.json';

  static String _computeSeedSignature(Uint8List bytes) {
    var hash = 0x811c9dc5;
    final step = bytes.length > 8192 ? bytes.length ~/ 2048 : 1;
    for (var i = 0; i < bytes.length; i += step) {
      hash ^= bytes[i];
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return '${bytes.length}_$hash';
  }

  /// Opens the local SQLite DB on native platforms (Android / iOS / Windows / macOS).
  /// Returns null on Web or during headless widget tests so the app falls back
  /// gracefully to in-memory seed data.
  static Future<VocabRepository?> openIfSupported() async {
    if (kIsWeb) return null;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final mainFile = File(p.join(docsDir.path, _mainDbFileName));
    final sigFile = File(p.join(docsDir.path, _seedSigFileName));

    final byteData = await rootBundle.load(_seedAssetPath);
    final bytes = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    final targetSig = _computeSeedSignature(bytes);
    final currentSig =
        await sigFile.exists() ? (await sigFile.readAsString()).trim() : '';

    if (!await mainFile.exists()) {
      await mainFile.create(recursive: true);
      await mainFile.writeAsBytes(bytes, flush: true);
      await sigFile.writeAsString(targetSig, flush: true);
    } else if (currentSig != targetSig) {
      // APK updated with a newer seed DB: preserve user_word_progress & custom word_lists,
      // refresh vocabulary, morphemes, and exam tables from the bundled seed asset.
      final preservedProgress = <WordProgress>[];
      final preservedLists = <WordListModel>[];
      try {
        final oldDb = AppDatabase(NativeDatabase(mainFile));
        final oldRepo = VocabRepository._(oldDb);
        preservedLists.addAll(await oldRepo.loadWordLists());
        final rows = await oldDb.customSelect(
          'SELECT word_key, status, is_starred, known_count, unknown_count, '
          'consecutive_known, fsrs_state, fsrs_step, stability, difficulty, '
          'elapsed_days, scheduled_days, reps, lapses, due_at, '
          'last_reviewed_at, learned_at, starred_at, updated_at '
          'FROM user_word_progress;',
        ).get();
        DateTime? fromMs(int? ms) =>
            ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
        for (final row in rows) {
          preservedProgress.add(
            WordProgress(
              wordKey: row.read<String>('word_key'),
              status: WordLearningStatus.fromDb(row.read<String>('status')),
              isStarred: row.read<int>('is_starred') == 1,
              knownCount: row.read<int>('known_count'),
              unknownCount: row.read<int>('unknown_count'),
              consecutiveKnown: row.read<int>('consecutive_known'),
              fsrsState: row.read<int>('fsrs_state'),
              fsrsStep: row.readNullable<int>('fsrs_step'),
              stability: row.readNullable<double>('stability'),
              difficulty: row.readNullable<double>('difficulty'),
              elapsedDays: row.read<int>('elapsed_days'),
              scheduledDays: row.read<int>('scheduled_days'),
              reps: row.read<int>('reps'),
              lapses: row.read<int>('lapses'),
              dueAt: fromMs(row.readNullable<int>('due_at')),
              lastReviewedAt: fromMs(row.readNullable<int>('last_reviewed_at')),
              learnedAt: fromMs(row.readNullable<int>('learned_at')),
              starredAt: fromMs(row.readNullable<int>('starred_at')),
              updatedAt: fromMs(row.readNullable<int>('updated_at')),
            ),
          );
        }
        await oldRepo.close();
      } catch (_) {
        // If old DB schema is unreadable, proceed with fresh seed replacement.
      }

      for (final suffix in const <String>['-wal', '-shm']) {
        final aux = File('${mainFile.path}$suffix');
        if (await aux.exists()) await aux.delete();
      }
      await mainFile.writeAsBytes(bytes, flush: true);

      if (preservedProgress.isNotEmpty || preservedLists.isNotEmpty) {
        final freshDb = AppDatabase(NativeDatabase(mainFile));
        final freshRepo = VocabRepository._(freshDb);
        await freshDb.transaction(() async {
          for (final progress in preservedProgress) {
            await freshRepo.saveProgress(progress);
          }
          if (preservedLists.isNotEmpty) {
            await freshRepo.saveWordLists(preservedLists);
          }
        });
        await freshRepo.close();
      }
      await sigFile.writeAsString(targetSig, flush: true);
    }

    final db = AppDatabase(NativeDatabase.createInBackground(mainFile));
    return VocabRepository._(db);
  }

  /// Loads all active words, morphemes, morpheme spans, CEEC past exam questions,
  /// and persisted user progress from local SQLite.
  Future<({
    List<VocabWord> words,
    List<MorphemeItem> morphemes,
    Map<String, WordProgress> progressByKey,
  })> loadAll() async {
    final morphemeRows = await _db.customSelect(
      'SELECT id, morpheme_key, type, canonical_form, variants_json, '
      'meaning_zh, meaning_en, origin, memory_tip, word_count '
      'FROM morphemes ORDER BY type, word_count DESC, canonical_form ASC;',
    ).get();

    final morphemeById = <int, MorphemeItem>{};
    final morphemes = <MorphemeItem>[];
    for (final row in morphemeRows) {
      final item = MorphemeItem(
        morphemeKey: row.read<String>('morpheme_key'),
        type: MorphemeType.fromDb(row.read<String>('type')),
        canonicalForm: row.read<String>('canonical_form'),
        variants: _decodeStringList(row.read<String>('variants_json')),
        meaningZh: row.read<String>('meaning_zh'),
        meaningEn: row.readNullable<String>('meaning_en'),
        origin: row.readNullable<String>('origin'),
        memoryTip: row.readNullable<String>('memory_tip'),
        wordCount: row.read<int>('word_count'),
      );
      morphemeById[row.read<int>('id')] = item;
      morphemes.add(item);
    }

    final spanRows = await _db.customSelect(
      'SELECT word_id, morpheme_id, order_index, matched_surface, span_start, span_end '
      'FROM word_morphemes ORDER BY word_id, order_index ASC;',
    ).get();

    final spansByWordId = <int, List<WordMorphemeChip>>{};
    for (final row in spanRows) {
      final wordId = row.read<int>('word_id');
      final m = morphemeById[row.read<int>('morpheme_id')];
      if (m == null) continue;
      spansByWordId.putIfAbsent(wordId, () => <WordMorphemeChip>[]).add(
            WordMorphemeChip(
              morphemeKey: m.morphemeKey,
              type: m.type,
              canonicalForm: m.canonicalForm,
              meaningZh: m.meaningZh,
              matchedSurface: row.read<String>('matched_surface'),
              orderIndex: row.read<int>('order_index'),
              spanStart: row.readNullable<int>('span_start'),
              spanEnd: row.readNullable<int>('span_end'),
            ),
          );
    }

    final examsByWordKey = <String, List<ExamQuestion>>{};
    try {
      final examRows = await _db.customSelect(
        'SELECT word_key, exam_year, section, question_no, role, target_surface, '
        'stem_en, options_json, answer_label, explanation_zh '
        'FROM word_exam_questions ORDER BY exam_year DESC, question_no ASC;',
      ).get();
      for (final row in examRows) {
        final wKey = row.read<String>('word_key');
        final optsRaw = _decodeDynamicList(row.read<String>('options_json'));
        final opts = optsRaw
            .whereType<Map<String, dynamic>>()
            .map(ExamOption.fromJson)
            .toList(growable: false);
        examsByWordKey.putIfAbsent(wKey, () => <ExamQuestion>[]).add(
              ExamQuestion(
                examYear: row.read<int>('exam_year'),
                section: row.read<String>('section'),
                questionNo: row.read<int>('question_no'),
                role: row.read<String>('role'),
                targetSurface: row.read<String>('target_surface'),
                stemEn: row.read<String>('stem_en'),
                options: opts,
                answerLabel: row.read<String>('answer_label'),
                explanationZh: row.read<String>('explanation_zh'),
              ),
            );
      }
    } catch (_) {
      // Seed DB without word_exam_questions table still loads cleanly.
    }

    final wordRows = await _db.customSelect(
      'SELECT id, word_key, raw_headword, word, pos, zh_meaning, en_definition, '
      'ipa, kk_phonetic, tts_text, gsat_level, appendix_category, variants_json, '
      'derived_forms_json, inflections_json, example_en, example_zh, root_breakdown, '
      'synonyms_json, notes, frequency_rank '
      'FROM words WHERE is_active = 1 ORDER BY gsat_level ASC, word_lower ASC;',
    ).get();

    final words = <VocabWord>[];
    for (final row in wordRows) {
      final id = row.read<int>('id');
      final wKey = row.read<String>('word_key');
      final derivedRaw =
          _decodeDynamicList(row.read<String>('derived_forms_json'));
      final derivedForms = derivedRaw
          .whereType<Map<String, dynamic>>()
          .map(DerivedForm.fromJson)
          .toList(growable: false);

      words.add(
        VocabWord(
          wordKey: wKey,
          rawHeadword: row.read<String>('raw_headword'),
          word: row.read<String>('word'),
          pos: row.read<String>('pos'),
          zhMeaning: row.read<String>('zh_meaning'),
          enDefinition: row.readNullable<String>('en_definition'),
          gsatLevel: row.read<int>('gsat_level'),
          appendixCategory:
              AppendixCategory.fromDb(row.readNullable<String>('appendix_category')),
          ipa: row.readNullable<String>('ipa'),
          kkPhonetic: row.readNullable<String>('kk_phonetic'),
          ttsText: row.readNullable<String>('tts_text'),
          variants: _decodeStringList(row.read<String>('variants_json')),
          derivedForms: derivedForms,
          inflections: _decodeStringList(row.read<String>('inflections_json')),
          exampleEn: row.readNullable<String>('example_en'),
          exampleZh: row.readNullable<String>('example_zh'),
          rootBreakdown: row.readNullable<String>('root_breakdown'),
          synonyms: _decodeStringList(row.read<String>('synonyms_json')),
          notes: row.readNullable<String>('notes'),
          frequencyRank: row.read<int>('frequency_rank'),
          morphemes: spansByWordId[id] ?? const <WordMorphemeChip>[],
          examQuestions: examsByWordKey[wKey] ?? const <ExamQuestion>[],
        ),
      );
    }

    final progressRows = await _db.customSelect(
      'SELECT word_key, status, is_starred, known_count, unknown_count, '
      'consecutive_known, fsrs_state, fsrs_step, stability, difficulty, '
      'elapsed_days, scheduled_days, reps, lapses, due_at, last_reviewed_at, '
      'learned_at, starred_at, updated_at FROM user_word_progress;',
    ).get();

    final progressByKey = <String, WordProgress>{};
    for (final row in progressRows) {
      final wKey = row.read<String>('word_key');
      DateTime? fromMs(int? ms) =>
          ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
      progressByKey[wKey] = WordProgress(
        wordKey: wKey,
        status: WordLearningStatus.fromDb(row.read<String>('status')),
        isStarred: row.read<int>('is_starred') == 1,
        knownCount: row.read<int>('known_count'),
        unknownCount: row.read<int>('unknown_count'),
        consecutiveKnown: row.read<int>('consecutive_known'),
        fsrsState: row.read<int>('fsrs_state'),
        fsrsStep: row.readNullable<int>('fsrs_step'),
        stability: row.readNullable<double>('stability'),
        difficulty: row.readNullable<double>('difficulty'),
        elapsedDays: row.read<int>('elapsed_days'),
        scheduledDays: row.read<int>('scheduled_days'),
        reps: row.read<int>('reps'),
        lapses: row.read<int>('lapses'),
        dueAt: fromMs(row.readNullable<int>('due_at')),
        lastReviewedAt: fromMs(row.readNullable<int>('last_reviewed_at')),
        learnedAt: fromMs(row.readNullable<int>('learned_at')),
        starredAt: fromMs(row.readNullable<int>('starred_at')),
        updatedAt: fromMs(row.readNullable<int>('updated_at')),
      );
    }

    return (
      words: words,
      morphemes: morphemes,
      progressByKey: progressByKey,
    );
  }

  /// Persists a single [WordProgress] snapshot atomically to `user_word_progress`.
  Future<void> saveProgress(WordProgress p) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      '''
      INSERT INTO user_word_progress (
        word_key, status, is_starred, known_count, unknown_count,
        consecutive_known, fsrs_state, fsrs_step, stability, difficulty,
        elapsed_days, scheduled_days, reps, lapses, due_at,
        last_reviewed_at, learned_at, starred_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(word_key) DO UPDATE SET
        status = excluded.status,
        is_starred = excluded.is_starred,
        known_count = excluded.known_count,
        unknown_count = excluded.unknown_count,
        consecutive_known = excluded.consecutive_known,
        fsrs_state = excluded.fsrs_state,
        fsrs_step = excluded.fsrs_step,
        stability = excluded.stability,
        difficulty = excluded.difficulty,
        elapsed_days = excluded.elapsed_days,
        scheduled_days = excluded.scheduled_days,
        reps = excluded.reps,
        lapses = excluded.lapses,
        due_at = excluded.due_at,
        last_reviewed_at = excluded.last_reviewed_at,
        learned_at = excluded.learned_at,
        starred_at = excluded.starred_at,
        updated_at = excluded.updated_at;
      ''',
      <Object?>[
        p.wordKey,
        p.status.dbValue,
        p.isStarred ? 1 : 0,
        p.knownCount,
        p.unknownCount,
        p.consecutiveKnown,
        p.fsrsState,
        p.fsrsStep,
        p.stability,
        p.difficulty,
        p.elapsedDays,
        p.scheduledDays,
        p.reps,
        p.lapses,
        p.dueAt?.millisecondsSinceEpoch,
        p.lastReviewedAt?.millisecondsSinceEpoch,
        p.learnedAt?.millisecondsSinceEpoch,
        p.starredAt?.millisecondsSinceEpoch,
        p.updatedAt?.millisecondsSinceEpoch ?? nowMs,
      ],
    );
  }

  Future<Map<String, int>> loadDailyReviewCounts() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docsDir.path, _dailyStatsFileName));
      if (!await file.exists()) return <String, int>{};
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return <String, int>{};
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return <String, int>{};
      final out = <String, int>{};
      for (final entry in decoded.entries) {
        final v = entry.value;
        if (v is num && v.toInt() > 0) {
          out[entry.key] = v.toInt();
        }
      }
      return out;
    } catch (_) {
      return <String, int>{};
    }
  }

  Future<void> saveDailyReviewCounts(Map<String, int> counts) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docsDir.path, _dailyStatsFileName));
      await file.writeAsString(jsonEncode(counts), flush: true);
    } catch (_) {
      // Ignore write failures gracefully.
    }
  }

  Future<Map<String, String>> loadMorphemeAnchors() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docsDir.path, _morphemeAnchorsFileName));
      if (!await file.exists()) return <String, String>{};
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return <String, String>{};
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return <String, String>{};
      return <String, String>{
        for (final e in decoded.entries)
          if (e.value is String && (e.value as String).trim().isNotEmpty)
            e.key: (e.value as String).trim(),
      };
    } catch (_) {
      return <String, String>{};
    }
  }

  Future<void> saveMorphemeAnchors(Map<String, String> anchors) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docsDir.path, _morphemeAnchorsFileName));
      await file.writeAsString(jsonEncode(anchors), flush: true);
    } catch (_) {}
  }

  Future<Map<String, ExamQuestionProgress>> loadExamProgress() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docsDir.path, _examProgressFileName));
      if (!await file.exists()) return <String, ExamQuestionProgress>{};
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return <String, ExamQuestionProgress>{};
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return <String, ExamQuestionProgress>{};
      }
      final out = <String, ExamQuestionProgress>{};
      for (final e in decoded.entries) {
        if (e.value is Map<String, dynamic>) {
          out[e.key] = ExamQuestionProgress.fromJson(
            e.key,
            e.value as Map<String, dynamic>,
          );
        }
      }
      return out;
    } catch (_) {
      return <String, ExamQuestionProgress>{};
    }
  }

  Future<void> saveExamProgress(
    Map<String, ExamQuestionProgress> map,
  ) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docsDir.path, _examProgressFileName));
      final encoded = <String, dynamic>{
        for (final e in map.entries) e.key: e.value.toJson(),
      };
      await file.writeAsString(jsonEncode(encoded), flush: true);
    } catch (_) {}
  }

  Future<void> clearAllUserData() async {
    try {
      await _db.customStatement('DELETE FROM user_word_progress;');
      final docsDir = await getApplicationDocumentsDirectory();
      for (final name in <String>[
        _dailyStatsFileName,
        _morphemeAnchorsFileName,
        _examProgressFileName,
      ]) {
        final file = File(p.join(docsDir.path, name));
        if (await file.exists()) {
          await file.writeAsString('{}', flush: true);
        }
      }
    } catch (_) {}
  }

  Future<List<WordListModel>> loadWordLists() async {
    try {
      final listRows = await _db.customSelect(
        'SELECT id, name, created_at FROM word_lists ORDER BY created_at ASC;',
      ).get();
      final itemRows = await _db.customSelect(
        'SELECT list_id, word_key FROM word_list_items ORDER BY added_at ASC;',
      ).get();
      final keysByList = <String, List<String>>{};
      for (final r in itemRows) {
        final lid = r.read<String>('list_id');
        final wk = r.read<String>('word_key');
        keysByList.putIfAbsent(lid, () => <String>[]).add(wk);
      }
      return listRows.map((r) {
        final id = r.read<String>('id');
        return WordListModel(
          id: id,
          name: r.read<String>('name'),
          createdAt: DateTime.fromMillisecondsSinceEpoch(r.read<int>('created_at')),
          wordKeys: keysByList[id] ?? const <String>[],
        );
      }).toList(growable: false);
    } catch (_) {
      return const <WordListModel>[];
    }
  }

  Future<void> saveWordLists(List<WordListModel> lists) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final listBaseMs = nowMs - lists.length * 10;
    await _db.transaction(() async {
      await _db.customStatement('DELETE FROM word_list_items;');
      await _db.customStatement('DELETE FROM word_lists;');
      for (var i = 0; i < lists.length; i++) {
        final list = lists[i];
        await _db.customStatement(
          'INSERT INTO word_lists (id, name, created_at) VALUES (?, ?, ?);',
          <Object?>[list.id, list.name, listBaseMs + i],
        );
        for (var j = 0; j < list.wordKeys.length; j++) {
          final wk = list.wordKeys[j];
          await _db.customStatement(
            'INSERT OR IGNORE INTO word_list_items (list_id, word_key, added_at) VALUES (?, ?, ?);',
            <Object?>[list.id, wk, nowMs + j],
          );
        }
      }
    });
  }

  Future<void> createWordList(WordListModel list) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      await _db.customStatement(
        'INSERT INTO word_lists (id, name, created_at) VALUES (?, ?, ?);',
        <Object?>[list.id, list.name, list.createdAt.millisecondsSinceEpoch],
      );
      for (final wk in list.wordKeys) {
        await _db.customStatement(
          'INSERT OR IGNORE INTO word_list_items (list_id, word_key, added_at) VALUES (?, ?, ?);',
          <Object?>[list.id, wk, nowMs],
        );
      }
    });
  }

  Future<void> renameWordList(String listId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    await _db.customStatement(
      'UPDATE word_lists SET name = ? WHERE id = ?;',
      <Object?>[trimmed, listId],
    );
  }

  Future<void> deleteWordList(String listId) async {
    await _db.customStatement(
      'DELETE FROM word_list_items WHERE list_id = ?;',
      <Object?>[listId],
    );
    await _db.customStatement(
      'DELETE FROM word_lists WHERE id = ?;',
      <Object?>[listId],
    );
  }

  Future<void> addWordToList(String listId, String wordKey) async {
    await _db.customStatement(
      'INSERT OR IGNORE INTO word_list_items (list_id, word_key, added_at) VALUES (?, ?, ?);',
      <Object?>[listId, wordKey, DateTime.now().millisecondsSinceEpoch],
    );
  }

  Future<void> removeWordFromList(String listId, String wordKey) async {
    await _db.customStatement(
      'DELETE FROM word_list_items WHERE list_id = ? AND word_key = ?;',
      <Object?>[listId, wordKey],
    );
  }

  Future<void> close() => _db.close();

  static List<String> _decodeStringList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList(growable: false);
      }
    } catch (_) {}
    return const <String>[];
  }

  static List<dynamic> _decodeDynamicList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded;
    } catch (_) {}
    return const <dynamic>[];
  }
}
