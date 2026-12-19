import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/services.dart' show rootBundle;

import '../models/vocab_models.dart';

@JS('localStorage.getItem')
external JSString? _lsGetItem(JSString key);

@JS('localStorage.setItem')
external void _lsSetItem(JSString key, JSString value);

/// Web/PWA repository that hydrates the full 6,166-word GSAT vocabulary bundle
/// from `assets/db/gsat_vocab_web.json` and persists user FSRS progress and
/// starred bookmarks in browser `localStorage` for offline-capable usage.
class VocabRepository {
  VocabRepository._(this._progressCache);

  static const String _webAssetPath = 'assets/db/gsat_vocab_web.json';
  static const String _progressStorageKey = 'gxtro_vocallow_progress_v1';
  static const String _dailyStatsStorageKey = 'gxtro_vocallow_daily_stats_v1';
  static const String _morphemeAnchorsKey = 'gxtro_vocallow_morpheme_anchors_v1';
  static const String _examProgressKey = 'gxtro_vocallow_exam_progress_v1';
  static const String _wordListsStorageKey = 'gxtro_vocallow_word_lists_v1';

  final Map<String, WordProgress> _progressCache;

  static Future<VocabRepository?> openIfSupported() async {
    return VocabRepository._(_loadProgressFromStorage());
  }

  static Map<String, WordProgress> _loadProgressFromStorage() {
    try {
      final raw = _lsGetItem(_progressStorageKey.toJS)?.toDart;
      if (raw == null || raw.isEmpty) return <String, WordProgress>{};
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return <String, WordProgress>{};

      final out = <String, WordProgress>{};
      for (final entry in decoded.entries) {
        final v = entry.value;
        if (v is! Map<String, dynamic>) continue;
        out[entry.key] = _progressFromJson(entry.key, v);
      }
      return out;
    } catch (_) {
      return <String, WordProgress>{};
    }
  }

  static void _persistProgressToStorage(Map<String, WordProgress> map) {
    try {
      final encoded = <String, dynamic>{
        for (final e in map.entries) e.key: _progressToJson(e.value),
      };
      _lsSetItem(_progressStorageKey.toJS, jsonEncode(encoded).toJS);
    } catch (_) {
      // Ignore storage quota or private-browsing write errors gracefully.
    }
  }

  Future<({
    List<VocabWord> words,
    List<MorphemeItem> morphemes,
    Map<String, WordProgress> progressByKey,
  })> loadAll() async {
    final rawJson = await rootBundle.loadString(_webAssetPath);
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;

    final rawMorphemes =
        decoded['morphemes'] as List<dynamic>? ?? const <dynamic>[];
    final morphemes = <MorphemeItem>[];
    for (final item in rawMorphemes) {
      if (item is! Map<String, dynamic>) continue;
      morphemes.add(
        MorphemeItem(
          morphemeKey: item['morpheme_key'] as String,
          type: MorphemeType.fromDb(item['type'] as String? ?? 'root'),
          canonicalForm: item['canonical_form'] as String,
          variants: _stringList(item['variants']),
          meaningZh: item['meaning_zh'] as String,
          meaningEn: item['meaning_en'] as String?,
          origin: item['origin'] as String?,
          memoryTip: item['memory_tip'] as String?,
          wordCount: (item['word_count'] as num?)?.toInt() ?? 0,
        ),
      );
    }

    final rawWords = decoded['words'] as List<dynamic>? ?? const <dynamic>[];
    final words = <VocabWord>[];
    for (var i = 0; i < rawWords.length; i++) {
      // Yield to the browser event loop every 600 words so first-open animations stay smooth.
      if (i > 0 && i % 600 == 0) {
        await Future<void>.delayed(Duration.zero);
      }
      final item = rawWords[i];
      if (item is! Map<String, dynamic>) continue;

      final derivedRaw =
          item['derived_forms'] as List<dynamic>? ?? const <dynamic>[];
      final derivedForms = derivedRaw
          .whereType<Map<String, dynamic>>()
          .map(DerivedForm.fromJson)
          .toList(growable: false);

      final morphemeChipsRaw =
          item['morphemes'] as List<dynamic>? ?? const <dynamic>[];
      final chips = <WordMorphemeChip>[];
      for (final m in morphemeChipsRaw) {
        if (m is! Map<String, dynamic>) continue;
        chips.add(
          WordMorphemeChip(
            morphemeKey: m['morpheme_key'] as String,
            type: MorphemeType.fromDb(m['type'] as String? ?? 'root'),
            canonicalForm: m['canonical_form'] as String,
            meaningZh: m['meaning_zh'] as String,
            matchedSurface: m['matched_surface'] as String? ?? '',
            orderIndex: (m['order_index'] as num?)?.toInt() ?? 0,
            spanStart: (m['span_start'] as num?)?.toInt(),
            spanEnd: (m['span_end'] as num?)?.toInt(),
          ),
        );
      }

      final examRaw =
          item['exam_questions'] as List<dynamic>? ?? const <dynamic>[];
      final exams = <ExamQuestion>[];
      for (final q in examRaw) {
        if (q is! Map<String, dynamic>) continue;
        final optsRaw = q['options'] as List<dynamic>? ?? const <dynamic>[];
        exams.add(
          ExamQuestion(
            examYear: (q['exam_year'] as num?)?.toInt() ?? 0,
            section: q['section'] as String? ?? '',
            questionNo: (q['question_no'] as num?)?.toInt() ?? 0,
            role: q['role'] as String? ?? 'tested',
            targetSurface: q['target_surface'] as String? ?? '',
            stemEn: q['stem_en'] as String? ?? '',
            options: optsRaw
                .whereType<Map<String, dynamic>>()
                .map(ExamOption.fromJson)
                .toList(growable: false),
            answerLabel: q['answer_label'] as String? ?? '',
            explanationZh: q['explanation_zh'] as String? ?? '',
          ),
        );
      }

      words.add(
        VocabWord(
          wordKey: item['word_key'] as String,
          rawHeadword: item['raw_headword'] as String,
          word: item['word'] as String,
          pos: item['pos'] as String,
          zhMeaning: item['zh_meaning'] as String,
          enDefinition: item['en_definition'] as String?,
          gsatLevel: (item['gsat_level'] as num?)?.toInt() ?? 0,
          appendixCategory:
              AppendixCategory.fromDb(item['appendix_category'] as String?),
          ipa: item['ipa'] as String?,
          kkPhonetic: item['kk_phonetic'] as String?,
          ttsText: item['tts_text'] as String?,
          variants: _stringList(item['variants']),
          derivedForms: derivedForms,
          inflections: _stringList(item['inflections']),
          exampleEn: item['example_en'] as String?,
          exampleZh: item['example_zh'] as String?,
          rootBreakdown: item['root_breakdown'] as String?,
          synonyms: _stringList(item['synonyms']),
          notes: item['notes'] as String?,
          frequencyRank: (item['frequency_rank'] as num?)?.toInt() ?? 999999,
          morphemes: chips,
          examQuestions: exams,
        ),
      );
    }

    return (
      words: words,
      morphemes: morphemes,
      progressByKey: Map<String, WordProgress>.from(_progressCache),
    );
  }

  Future<void> saveProgress(WordProgress p) async {
    _progressCache[p.wordKey] = p;
    _persistProgressToStorage(_progressCache);
  }

  Future<Map<String, int>> loadDailyReviewCounts() async {
    try {
      final raw = _lsGetItem(_dailyStatsStorageKey.toJS)?.toDart;
      if (raw == null || raw.isEmpty) return <String, int>{};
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
      _lsSetItem(_dailyStatsStorageKey.toJS, jsonEncode(counts).toJS);
    } catch (_) {
      // Ignore storage quota or private-browsing write errors gracefully.
    }
  }

  Future<Map<String, String>> loadMorphemeAnchors() async {
    try {
      final raw = _lsGetItem(_morphemeAnchorsKey.toJS)?.toDart;
      if (raw == null || raw.isEmpty) return <String, String>{};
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
      _lsSetItem(_morphemeAnchorsKey.toJS, jsonEncode(anchors).toJS);
    } catch (_) {}
  }

  Future<Map<String, ExamQuestionProgress>> loadExamProgress() async {
    try {
      final raw = _lsGetItem(_examProgressKey.toJS)?.toDart;
      if (raw == null || raw.isEmpty) return <String, ExamQuestionProgress>{};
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
      final encoded = <String, dynamic>{
        for (final e in map.entries) e.key: e.value.toJson(),
      };
      _lsSetItem(_examProgressKey.toJS, jsonEncode(encoded).toJS);
    } catch (_) {}
  }

  Future<void> clearAllUserData() async {
    _progressCache.clear();
    try {
      _lsSetItem(_progressStorageKey.toJS, '{}'.toJS);
      _lsSetItem(_dailyStatsStorageKey.toJS, '{}'.toJS);
      _lsSetItem(_examProgressKey.toJS, '{}'.toJS);
      _lsSetItem(_morphemeAnchorsKey.toJS, '{}'.toJS);
    } catch (_) {}
  }

  Future<void> close() async {}

  static List<String> _stringList(dynamic raw) {
    if (raw is! List) return const <String>[];
    return raw.map((e) => e.toString()).toList(growable: false);
  }

  static WordProgress _progressFromJson(
    String wordKey,
    Map<String, dynamic> j,
  ) {
    DateTime? fromMs(dynamic v) => v is num
        ? DateTime.fromMillisecondsSinceEpoch(v.toInt())
        : null;
    return WordProgress(
      wordKey: wordKey,
      status: WordLearningStatus.fromDb(j['s'] as String? ?? 'new'),
      isStarred: j['st'] == true,
      knownCount: (j['kc'] as num?)?.toInt() ?? 0,
      unknownCount: (j['uc'] as num?)?.toInt() ?? 0,
      consecutiveKnown: (j['ck'] as num?)?.toInt() ?? 0,
      fsrsState: (j['fs'] as num?)?.toInt() ?? 0,
      fsrsStep: (j['fp'] as num?)?.toInt(),
      stability: (j['sb'] as num?)?.toDouble(),
      difficulty: (j['df'] as num?)?.toDouble(),
      elapsedDays: (j['ed'] as num?)?.toInt() ?? 0,
      scheduledDays: (j['sd'] as num?)?.toInt() ?? 0,
      reps: (j['rp'] as num?)?.toInt() ?? 0,
      lapses: (j['lp'] as num?)?.toInt() ?? 0,
      dueAt: fromMs(j['du']),
      lastReviewedAt: fromMs(j['lr']),
      learnedAt: fromMs(j['la']),
      starredAt: fromMs(j['sa']),
      updatedAt: fromMs(j['ua']),
    );
  }

  static Map<String, dynamic> _progressToJson(WordProgress p) {
    return <String, dynamic>{
      's': p.status.dbValue,
      if (p.isStarred) 'st': true,
      if (p.knownCount > 0) 'kc': p.knownCount,
      if (p.unknownCount > 0) 'uc': p.unknownCount,
      if (p.consecutiveKnown > 0) 'ck': p.consecutiveKnown,
      if (p.fsrsState != 0) 'fs': p.fsrsState,
      if (p.fsrsStep != null) 'fp': p.fsrsStep,
      if (p.stability != null) 'sb': p.stability,
      if (p.difficulty != null) 'df': p.difficulty,
      if (p.elapsedDays > 0) 'ed': p.elapsedDays,
      if (p.scheduledDays > 0) 'sd': p.scheduledDays,
      if (p.reps > 0) 'rp': p.reps,
      if (p.lapses > 0) 'lp': p.lapses,
      if (p.dueAt != null) 'du': p.dueAt!.millisecondsSinceEpoch,
      if (p.lastReviewedAt != null)
        'lr': p.lastReviewedAt!.millisecondsSinceEpoch,
      if (p.learnedAt != null) 'la': p.learnedAt!.millisecondsSinceEpoch,
      if (p.starredAt != null) 'sa': p.starredAt!.millisecondsSinceEpoch,
      'ua': DateTime.now().millisecondsSinceEpoch,
    };
  }

  Future<List<WordListModel>> loadWordLists() async {
    try {
      final raw = _lsGetItem(_wordListsStorageKey.toJS)?.toDart;
      if (raw == null || raw.isEmpty) return const <WordListModel>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <WordListModel>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(WordListModel.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const <WordListModel>[];
    }
  }

  Future<void> saveWordLists(List<WordListModel> lists) async {
    try {
      final encoded = lists.map((l) => l.toJson()).toList(growable: false);
      _lsSetItem(_wordListsStorageKey.toJS, jsonEncode(encoded).toJS);
    } catch (_) {}
  }

  Future<void> createWordList(WordListModel list) async {
    final current = List<WordListModel>.from(await loadWordLists());
    current.add(list);
    await saveWordLists(current);
  }

  Future<void> renameWordList(String listId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final current = await loadWordLists();
    final updated = current
        .map((l) => l.id == listId ? l.copyWith(name: trimmed) : l)
        .toList(growable: false);
    await saveWordLists(updated);
  }

  Future<void> deleteWordList(String listId) async {
    final current = await loadWordLists();
    final updated = current.where((l) => l.id != listId).toList(growable: false);
    await saveWordLists(updated);
  }

  Future<void> addWordToList(String listId, String wordKey) async {
    final current = await loadWordLists();
    final updated = current.map((l) {
      if (l.id != listId || l.wordKeys.contains(wordKey)) return l;
      return l.copyWith(wordKeys: <String>[...l.wordKeys, wordKey]);
    }).toList(growable: false);
    await saveWordLists(updated);
  }

  Future<void> removeWordFromList(String listId, String wordKey) async {
    final current = await loadWordLists();
    final updated = current.map((l) {
      if (l.id != listId) return l;
      return l.copyWith(
        wordKeys: l.wordKeys.where((k) => k != wordKey).toList(growable: false),
      );
    }).toList(growable: false);
    await saveWordLists(updated);
  }
}
