import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db/vocab_repository.dart';
import '../data/models/passage_models.dart';
import '../data/models/vocab_models.dart';
import '../data/seed/sample_seed_data.dart';
import '../domain/srs/fsrs_service.dart';
import '../services/pronunciation_service.dart';

/// User-configurable study & UX preferences.
@immutable
class AppSettings {
  const AppSettings({
    this.dailyGoal = 20,
    this.reverseSwipeDirection = false,
    this.phoneticNotation = PhoneticNotation.kk,
    this.autoSpeakOnFlip = false,
    this.preferOnlineHumanVoice = true,
    this.englishDefinitionFirst = false,
    this.shuffleNewWords = true,
    this.prioritizeHighFreq = false,
    this.dailyMixLevels = const <int>{1, 2, 3, 4, 5, 6},
    this.themePreference = VocallowThemePreference.system,
    this.desiredRetention = 0.90,
    this.hasCompletedTutorial = false,
  });

  final int dailyGoal;

  /// false (default): Right = Known, Left = Unknown.
  /// true (left-handed): Left = Known, Right = Unknown.
  final bool reverseSwipeDirection;
  final PhoneticNotation phoneticNotation;
  final bool autoSpeakOnFlip;

  /// When true on Web, single words play studio US human pronunciation first
  /// with automatic fallback to natural browser TTS when offline.
  final bool preferOnlineHumanVoice;

  /// When true, card back shows Learner's English definition first; tap to reveal Chinese.
  final bool englishDefinitionFirst;

  /// When true, new words in review decks are smart-shuffled (FSRS due -> past-exam -> shuffled new)
  /// instead of always starting alphabetically from A.
  final bool shuffleNewWords;

  /// When true, Lv.3–6 past-exam high-frequency words are prioritized inside
  /// due & new review buckets.
  final bool prioritizeHighFreq;

  /// Selected GSAT levels (1..6) included in Daily Mix & Unlearned review decks.
  final Set<int> dailyMixLevels;
  final VocallowThemePreference themePreference;
  final double desiredRetention;
  final bool hasCompletedTutorial;

  ThemeMode get materialThemeMode {
    switch (themePreference) {
      case VocallowThemePreference.light:
      case VocallowThemePreference.studioLight:
        return ThemeMode.light;
      case VocallowThemePreference.dark:
      case VocallowThemePreference.studioDark:
        return ThemeMode.dark;
      case VocallowThemePreference.system:
        return ThemeMode.system;
    }
  }

  AppSettings copyWith({
    int? dailyGoal,
    bool? reverseSwipeDirection,
    PhoneticNotation? phoneticNotation,
    bool? autoSpeakOnFlip,
    bool? preferOnlineHumanVoice,
    bool? englishDefinitionFirst,
    bool? shuffleNewWords,
    bool? prioritizeHighFreq,
    Set<int>? dailyMixLevels,
    VocallowThemePreference? themePreference,
    double? desiredRetention,
    bool? hasCompletedTutorial,
  }) {
    return AppSettings(
      dailyGoal: dailyGoal ?? this.dailyGoal,
      reverseSwipeDirection:
          reverseSwipeDirection ?? this.reverseSwipeDirection,
      phoneticNotation: phoneticNotation ?? this.phoneticNotation,
      autoSpeakOnFlip: autoSpeakOnFlip ?? this.autoSpeakOnFlip,
      preferOnlineHumanVoice:
          preferOnlineHumanVoice ?? this.preferOnlineHumanVoice,
      englishDefinitionFirst:
          englishDefinitionFirst ?? this.englishDefinitionFirst,
      shuffleNewWords: shuffleNewWords ?? this.shuffleNewWords,
      prioritizeHighFreq: prioritizeHighFreq ?? this.prioritizeHighFreq,
      dailyMixLevels: dailyMixLevels ?? this.dailyMixLevels,
      themePreference: themePreference ?? this.themePreference,
      desiredRetention: desiredRetention ?? this.desiredRetention,
      hasCompletedTutorial: hasCompletedTutorial ?? this.hasCompletedTutorial,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier({bool persist = true}) : super(const AppSettings()) {
    if (persist) {
      _restore();
    }
  }

  static const String _prefix = 'settings.';

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      const d = AppSettings();
      final levels = (prefs.getStringList('${_prefix}dailyMixLevels') ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .where((l) => l >= 1 && l <= 6)
          .toSet();
      state = AppSettings(
        dailyGoal: (prefs.getInt('${_prefix}dailyGoal') ?? d.dailyGoal).clamp(10, 100),
        reverseSwipeDirection:
            prefs.getBool('${_prefix}reverseSwipeDirection') ?? d.reverseSwipeDirection,
        phoneticNotation: _enumByName(
          PhoneticNotation.values,
          prefs.getString('${_prefix}phoneticNotation'),
          d.phoneticNotation,
        ),
        autoSpeakOnFlip: prefs.getBool('${_prefix}autoSpeakOnFlip') ?? d.autoSpeakOnFlip,
        preferOnlineHumanVoice:
            prefs.getBool('${_prefix}preferOnlineHumanVoice') ?? d.preferOnlineHumanVoice,
        englishDefinitionFirst:
            prefs.getBool('${_prefix}englishDefinitionFirst') ?? d.englishDefinitionFirst,
        shuffleNewWords: prefs.getBool('${_prefix}shuffleNewWords') ?? d.shuffleNewWords,
        prioritizeHighFreq:
            prefs.getBool('${_prefix}prioritizeHighFreq') ?? d.prioritizeHighFreq,
        dailyMixLevels: levels.isEmpty ? d.dailyMixLevels : levels,
        themePreference: _enumByName(
          VocallowThemePreference.values,
          prefs.getString('${_prefix}themePreference'),
          d.themePreference,
        ),
        desiredRetention: prefs.getDouble('${_prefix}desiredRetention') ?? d.desiredRetention,
        hasCompletedTutorial:
            prefs.getBool('${_prefix}hasCompletedTutorial') ?? d.hasCompletedTutorial,
      );
    } catch (_) {
      // Storage unavailable (e.g. unit tests): keep defaults.
    }
    if (mounted) {
      addListener(_persist, fireImmediately: false);
    }
  }

  static T _enumByName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  Future<void> _persist(AppSettings s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('${_prefix}dailyGoal', s.dailyGoal);
      await prefs.setBool('${_prefix}reverseSwipeDirection', s.reverseSwipeDirection);
      await prefs.setString('${_prefix}phoneticNotation', s.phoneticNotation.name);
      await prefs.setBool('${_prefix}autoSpeakOnFlip', s.autoSpeakOnFlip);
      await prefs.setBool('${_prefix}preferOnlineHumanVoice', s.preferOnlineHumanVoice);
      await prefs.setBool('${_prefix}englishDefinitionFirst', s.englishDefinitionFirst);
      await prefs.setBool('${_prefix}shuffleNewWords', s.shuffleNewWords);
      await prefs.setBool('${_prefix}prioritizeHighFreq', s.prioritizeHighFreq);
      await prefs.setStringList(
        '${_prefix}dailyMixLevels',
        (s.dailyMixLevels.toList()..sort()).map((e) => '$e').toList(),
      );
      await prefs.setString('${_prefix}themePreference', s.themePreference.name);
      await prefs.setDouble('${_prefix}desiredRetention', s.desiredRetention);
      await prefs.setBool('${_prefix}hasCompletedTutorial', s.hasCompletedTutorial);
    } catch (_) {}
  }

  void setDailyGoal(int goal) =>
      state = state.copyWith(dailyGoal: goal.clamp(10, 100));

  void toggleSwipeDirection() =>
      state = state.copyWith(reverseSwipeDirection: !state.reverseSwipeDirection);

  void setPhoneticNotation(PhoneticNotation notation) =>
      state = state.copyWith(phoneticNotation: notation);

  void setAutoSpeakOnFlip(bool enabled) =>
      state = state.copyWith(autoSpeakOnFlip: enabled);

  void setPreferOnlineHumanVoice(bool enabled) =>
      state = state.copyWith(preferOnlineHumanVoice: enabled);

  void setEnglishDefinitionFirst(bool enabled) =>
      state = state.copyWith(englishDefinitionFirst: enabled);

  void setShuffleNewWords(bool enabled) =>
      state = state.copyWith(shuffleNewWords: enabled);

  void setPrioritizeHighFreq(bool enabled) =>
      state = state.copyWith(prioritizeHighFreq: enabled);

  void toggleDailyMixLevel(int level) {
    if (level < 1 || level > 6) return;
    final next = Set<int>.from(state.dailyMixLevels);
    if (next.contains(level)) {
      if (next.length <= 1) return; // Always keep at least one level selected.
      next.remove(level);
    } else {
      next.add(level);
    }
    state = state.copyWith(dailyMixLevels: next);
  }

  void setDailyMixLevels(Set<int> levels) {
    final valid = levels.where((l) => l >= 1 && l <= 6).toSet();
    if (valid.isEmpty) return;
    state = state.copyWith(dailyMixLevels: valid);
  }

  void setThemePreference(VocallowThemePreference pref) =>
      state = state.copyWith(themePreference: pref);

  void markTutorialCompleted() =>
      state = state.copyWith(hasCompletedTutorial: true);

  void resetTutorial() =>
      state = state.copyWith(hasCompletedTutorial: false);
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>(
  (ref) => AppSettingsNotifier(),
);

final fsrsServiceProvider = Provider<FsrsService>((ref) {
  final retention = ref.watch(
    appSettingsProvider.select((s) => s.desiredRetention),
  );
  return FsrsService(desiredRetention: retention, maximumInterval: 90);
});

final pronunciationServiceProvider = Provider<PronunciationService>((ref) {
  final service = PronunciationService()
    ..preferOnlineHumanVoice =
        ref.read(appSettingsProvider).preferOnlineHumanVoice;
  ref.listen<bool>(
    appSettingsProvider.select((s) => s.preferOnlineHumanVoice),
    (_, next) => service.preferOnlineHumanVoice = next,
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Formats a local calendar date as `YYYY-MM-DD`.
String formatLocalDateKey(DateTime date) {
  final local = date.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Computes today's review count, active consecutive streak days, and the
/// 7-day rolling window (`[today-6d, ..., today]`) from [countsByDate].
({int todayCount, int streakDays, List<int> weeklyCounts}) computeDailyStats(
  Map<String, int> countsByDate, {
  DateTime? now,
}) {
  final localNow = (now ?? DateTime.now()).toLocal();
  final today = DateTime(localNow.year, localNow.month, localNow.day);

  final weekly = <int>[];
  for (var offset = 6; offset >= 0; offset--) {
    final day = today.subtract(Duration(days: offset));
    weekly.add(countsByDate[formatLocalDateKey(day)] ?? 0);
  }
  final todayCount = weekly.last;

  var streak = 0;
  var cursor = todayCount > 0 ? today : today.subtract(const Duration(days: 1));
  while ((countsByDate[formatLocalDateKey(cursor)] ?? 0) > 0) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }

  return (
    todayCount: todayCount,
    streakDays: streak,
    weeklyCounts: weekly,
  );
}

/// Aggregate repository state holding words, morphemes, user progress, and daily stats.
@immutable
class VocabStoreState {
  const VocabStoreState({
    required this.words,
    required this.morphemes,
    required this.progressByKey,
    required this.todayReviewedCount,
    required this.streakDays,
    required this.weeklyReviewCounts,
    this.dailyCountsByDate = const <String, int>{},
    this.morphemeAnchorByKey = const <String, String>{},
    this.examProgressById = const <String, ExamQuestionProgress>{},
    required this.vocabPackTitle,
    required this.vocabPackVersion,
  });

  final List<VocabWord> words;
  final List<MorphemeItem> morphemes;
  final Map<String, WordProgress> progressByKey;
  final int todayReviewedCount;
  final int streakDays;

  /// Last 7 days counts (index 0 = 6 days ago, index 6 = today).
  final List<int> weeklyReviewCounts;
  final Map<String, int> dailyCountsByDate;

  /// User-selected anchor word per morphemeKey.
  final Map<String, String> morphemeAnchorByKey;

  /// User-persisted bookmark/archive progress for CEEC past exam questions.
  final Map<String, ExamQuestionProgress> examProgressById;
  final String vocabPackTitle;
  final String vocabPackVersion;

  VocabWord? wordByKey(String key) {
    for (final w in words) {
      if (w.wordKey == key) return w;
    }
    return null;
  }

  MorphemeItem? morphemeByKey(String key) {
    for (final m in morphemes) {
      if (m.morphemeKey == key) return m;
    }
    return null;
  }

  WordProgress progressFor(String wordKey) {
    return progressByKey[wordKey] ?? WordProgress(wordKey: wordKey);
  }

  ExamQuestionProgress examProgressFor(String examId) {
    return examProgressById[examId] ?? ExamQuestionProgress(examId: examId);
  }

  List<ExamQuestion> get allUniqueExamQuestions {
    final map = <String, ExamQuestion>{};
    for (final w in words) {
      for (final q in w.examQuestions) {
        if (q.options.length < 4) continue;
        map.putIfAbsent(q.examId, () => q);
      }
    }
    final list = map.values.toList()
      ..sort((a, b) {
        final yc = b.examYear.compareTo(a.examYear);
        if (yc != 0) return yc;
        return a.questionNo.compareTo(b.questionNo);
      });
    return list;
  }

  int get totalStarredExamCount =>
      examProgressById.values.where((e) => e.isStarred).length;

  int get totalArchivedExamCount =>
      examProgressById.values.where((e) => e.isArchived).length;

  List<VocabWord> get coreGsatWords =>
      words.where((w) => w.gsatLevel >= 1 && w.gsatLevel <= 6).toList();

  /// Lv.3–6 core vocabulary appearing in 106–115 GSAT past exam options.
  List<VocabWord> get highFreqWords => words
      .where(
        (w) =>
            w.gsatLevel >= 3 &&
            w.gsatLevel <= 6 &&
            w.examQuestions.isNotEmpty,
      )
      .toList();

  int get unlearnedHighFreqCount {
    var count = 0;
    for (final w in highFreqWords) {
      if (progressFor(w.wordKey).status != WordLearningStatus.learned) {
        count++;
      }
    }
    return count;
  }

  List<VocabWord> wordsForLevel(int level) =>
      words.where((w) => w.gsatLevel == level && w.appendixCategory == null).toList();

  List<VocabWord> wordsForAppendix(AppendixCategory category) =>
      words.where((w) => w.appendixCategory == category).toList();

  List<VocabWord> wordsForMorpheme(String morphemeKey) => words
      .where((w) => w.morphemes.any((m) => m.morphemeKey == morphemeKey))
      .toList();

  int get totalLearnedCount => progressByKey.values
      .where((p) => p.status == WordLearningStatus.learned)
      .length;

  int get totalStarredCount =>
      progressByKey.values.where((p) => p.isStarred).length;

  int get unlearnedAndLearningCount {
    var count = 0;
    for (final w in coreGsatWords) {
      final status = progressFor(w.wordKey).status;
      if (status != WordLearningStatus.learned) {
        count++;
      }
    }
    return count;
  }

  double levelProgressRatio(int level) {
    final levelWords = wordsForLevel(level);
    if (levelWords.isEmpty) return 0;
    final learned = levelWords
        .where((w) => progressFor(w.wordKey).status == WordLearningStatus.learned)
        .length;
    return learned / levelWords.length;
  }

  VocabStoreState copyWith({
    List<VocabWord>? words,
    List<MorphemeItem>? morphemes,
    Map<String, WordProgress>? progressByKey,
    int? todayReviewedCount,
    int? streakDays,
    List<int>? weeklyReviewCounts,
    Map<String, int>? dailyCountsByDate,
    Map<String, String>? morphemeAnchorByKey,
    Map<String, ExamQuestionProgress>? examProgressById,
    String? vocabPackTitle,
    String? vocabPackVersion,
  }) {
    return VocabStoreState(
      words: words ?? this.words,
      morphemes: morphemes ?? this.morphemes,
      progressByKey: progressByKey ?? this.progressByKey,
      todayReviewedCount: todayReviewedCount ?? this.todayReviewedCount,
      streakDays: streakDays ?? this.streakDays,
      weeklyReviewCounts: weeklyReviewCounts ?? this.weeklyReviewCounts,
      dailyCountsByDate: dailyCountsByDate ?? this.dailyCountsByDate,
      morphemeAnchorByKey: morphemeAnchorByKey ?? this.morphemeAnchorByKey,
      examProgressById: examProgressById ?? this.examProgressById,
      vocabPackTitle: vocabPackTitle ?? this.vocabPackTitle,
      vocabPackVersion: vocabPackVersion ?? this.vocabPackVersion,
    );
  }
}

class VocabStoreNotifier extends StateNotifier<VocabStoreState> {
  VocabStoreNotifier(this._ref)
      : super(
          VocabStoreState(
            words: SampleSeedData.words,
            morphemes: SampleSeedData.morphemes,
            progressByKey: SampleSeedData.initialProgress(),
            todayReviewedCount: 0,
            streakDays: 0,
            weeklyReviewCounts: const <int>[0, 0, 0, 0, 0, 0, 0],
            dailyCountsByDate: const <String, int>{},
            vocabPackTitle: '大考中心 111 學年度詞彙表（示範樣本）',
            vocabPackVersion: '1.0.0-sample',
          ),
        ) {
    unawaited(_hydrateFromSqlite());
  }

  final Ref _ref;
  VocabRepository? _repo;

  Future<void> _hydrateFromSqlite() async {
    try {
      final repo = await VocabRepository.openIfSupported();
      if (repo == null || !mounted) return;
      _repo = repo;
      final loaded = await repo.loadAll();
      final dailyCounts = await repo.loadDailyReviewCounts();
      final anchors = await repo.loadMorphemeAnchors();
      final examProgress = await repo.loadExamProgress();
      if (!mounted || loaded.words.isEmpty) return;

      final stats = computeDailyStats(dailyCounts);
      state = state.copyWith(
        words: loaded.words,
        morphemes: loaded.morphemes.isNotEmpty
            ? loaded.morphemes
            : state.morphemes,
        progressByKey: loaded.progressByKey,
        dailyCountsByDate: dailyCounts,
        morphemeAnchorByKey: anchors,
        examProgressById: examProgress,
        todayReviewedCount: stats.todayCount,
        streakDays: stats.streakDays,
        weeklyReviewCounts: stats.weeklyCounts,
        vocabPackTitle: '大考中心 111 學年度詞彙表（離線完整版 ${loaded.words.length} 詞）',
        vocabPackVersion: '1.0.0-phaseA',
      );
    } catch (_) {
      // Keep sample data fallback if native SQLite initialization fails.
    }
  }

  @override
  void dispose() {
    unawaited(_repo?.close());
    super.dispose();
  }

  /// Applies a binary swipe decision via [FsrsService] and returns the result
  /// along with an atomic [UndoEntry] snapshot.
  ({SwipeReviewResult result, UndoEntry undoEntry}) recordSwipe({
    required String wordKey,
    required SwipeDecision decision,
    required bool isRequeueAttempt,
    Duration? responseTime,
    bool didFlip = false,
  }) {
    final previous = state.progressFor(wordKey);
    final fsrsService = _ref.read(fsrsServiceProvider);
    final reviewResult = fsrsService.review(
      current: previous,
      decision: decision,
      isRequeueAttempt: isRequeueAttempt,
      responseTime: responseTime,
      didFlip: didFlip,
    );

    final nextMap = Map<String, WordProgress>.from(state.progressByKey)
      ..[wordKey] = reviewResult.updatedProgress;

    final todayKey = formatLocalDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyCountsByDate);
    nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + 1;
    final stats = computeDailyStats(nextDaily);

    state = state.copyWith(
      progressByKey: nextMap,
      dailyCountsByDate: nextDaily,
      todayReviewedCount: stats.todayCount,
      streakDays: stats.streakDays,
      weeklyReviewCounts: stats.weeklyCounts,
    );
    unawaited(_repo?.saveProgress(reviewResult.updatedProgress));
    unawaited(_repo?.saveDailyReviewCounts(nextDaily));

    final undoEntry = UndoEntry(
      wordKey: wordKey,
      decision: decision,
      previousProgress: previous,
      isRequeueAttempt: isRequeueAttempt,
      wasRequeueInserted: reviewResult.shouldRequeueInSession,
      autoStarredTriggered: reviewResult.autoStarredNow,
    );

    return (result: reviewResult, undoEntry: undoEntry);
  }

  /// Atomically rolls back the last swipe using its captured [UndoEntry].
  void undoSwipe(UndoEntry entry) {
    final nextMap = Map<String, WordProgress>.from(state.progressByKey);
    if (entry.previousProgress.status == WordLearningStatus.newWord &&
        !entry.previousProgress.isStarred &&
        entry.previousProgress.reps == 0) {
      nextMap.remove(entry.wordKey);
    } else {
      nextMap[entry.wordKey] = entry.previousProgress;
    }

    final todayKey = formatLocalDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyCountsByDate);
    final currentToday = nextDaily[todayKey] ?? 0;
    if (currentToday > 1) {
      nextDaily[todayKey] = currentToday - 1;
    } else {
      nextDaily.remove(todayKey);
    }
    final stats = computeDailyStats(nextDaily);

    state = state.copyWith(
      progressByKey: nextMap,
      dailyCountsByDate: nextDaily,
      todayReviewedCount: stats.todayCount,
      streakDays: stats.streakDays,
      weeklyReviewCounts: stats.weeklyCounts,
    );
    unawaited(_repo?.saveProgress(entry.previousProgress));
    unawaited(_repo?.saveDailyReviewCounts(nextDaily));
  }

  /// Saves or clears the user's personal "記憶救星" (anchor word) for [morphemeKey].
  void setMorphemeAnchor(String morphemeKey, String anchorWord) {
    final trimmed = anchorWord.trim();
    final next = Map<String, String>.from(state.morphemeAnchorByKey);
    if (trimmed.isEmpty) {
      next.remove(morphemeKey);
    } else {
      next[morphemeKey] = trimmed;
    }
    state = state.copyWith(morphemeAnchorByKey: next);
    unawaited(_repo?.saveMorphemeAnchors(next));
  }

  /// Toggles the starred bookmark on a CEEC past exam question.
  void toggleExamStar(String examId) {
    final current = state.examProgressFor(examId);
    final updated = current.copyWith(
      isStarred: !current.isStarred,
      updatedAt: DateTime.now().toUtc(),
    );
    final next = Map<String, ExamQuestionProgress>.from(state.examProgressById)
      ..[examId] = updated;
    state = state.copyWith(examProgressById: next);
    unawaited(_repo?.saveExamProgress(next));
  }

  /// Toggles the archived (mastered) state on a CEEC past exam question.
  void toggleExamArchive(String examId) {
    final current = state.examProgressFor(examId);
    final updated = current.copyWith(
      isArchived: !current.isArchived,
      updatedAt: DateTime.now().toUtc(),
    );
    final next = Map<String, ExamQuestionProgress>.from(state.examProgressById)
      ..[examId] = updated;
    state = state.copyWith(examProgressById: next);
    unawaited(_repo?.saveExamProgress(next));
  }

  /// Records a past exam attempt.
  void recordExamAnswer(String examId, {required bool isCorrect}) {
    final current = state.examProgressFor(examId);
    final updated = current.copyWith(
      attempts: current.attempts + 1,
      correctCount: current.correctCount + (isCorrect ? 1 : 0),
      updatedAt: DateTime.now().toUtc(),
    );
    final next = Map<String, ExamQuestionProgress>.from(state.examProgressById)
      ..[examId] = updated;
    state = state.copyWith(examProgressById: next);
    unawaited(_repo?.saveExamProgress(next));
  }

  /// Resets all user progress, daily review counts, and exam bookmarks/archives.
  void resetAllRecords() {
    state = state.copyWith(
      progressByKey: const <String, WordProgress>{},
      dailyCountsByDate: const <String, int>{},
      examProgressById: const <String, ExamQuestionProgress>{},
      morphemeAnchorByKey: const <String, String>{},
      todayReviewedCount: 0,
      streakDays: 0,
      weeklyReviewCounts: const <int>[0, 0, 0, 0, 0, 0, 0],
    );
    unawaited(_repo?.clearAllUserData());
  }

  static const String _devSnapshotKey = 'vocallow_dev_snapshot_v1';

  /// Developer Mode helper: saves a full snapshot of real user progress.
  Future<void> devSaveUserSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = <String, dynamic>{
      'savedAt': DateTime.now().toIso8601String(),
      'progressByKey': state.progressByKey.map(
        (k, v) => MapEntry<String, dynamic>(k, v.toJson()),
      ),
      'dailyCountsByDate': state.dailyCountsByDate,
      'examProgressById': state.examProgressById.map(
        (k, v) => MapEntry<String, dynamic>(k, v.toJson()),
      ),
      'morphemeAnchorByKey': state.morphemeAnchorByKey,
    };
    await prefs.setString(_devSnapshotKey, jsonEncode(payload));
  }

  /// Developer Mode helper: checks whether a saved user snapshot exists.
  Future<bool> hasDevSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_devSnapshotKey);
  }

  /// Developer Mode helper: restores the previously saved user progress snapshot.
  Future<bool> devRestoreUserSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_devSnapshotKey);
    if (raw == null || raw.isEmpty) return false;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    final rawProgress =
        decoded['progressByKey'] as Map<String, dynamic>? ?? const {};
    final restoredProgress = <String, WordProgress>{};
    for (final entry in rawProgress.entries) {
      if (entry.value is Map<String, dynamic>) {
        restoredProgress[entry.key] =
            WordProgress.fromJson(entry.value as Map<String, dynamic>);
      }
    }

    final rawDaily =
        decoded['dailyCountsByDate'] as Map<String, dynamic>? ?? const {};
    final restoredDaily = rawDaily.map(
      (k, v) => MapEntry<String, int>(k, (v as num?)?.toInt() ?? 0),
    );

    final rawExams =
        decoded['examProgressById'] as Map<String, dynamic>? ?? const {};
    final restoredExams = <String, ExamQuestionProgress>{};
    for (final entry in rawExams.entries) {
      if (entry.value is Map<String, dynamic>) {
        restoredExams[entry.key] = ExamQuestionProgress.fromJson(
          entry.key,
          entry.value as Map<String, dynamic>,
        );
      }
    }

    final rawAnchors =
        decoded['morphemeAnchorByKey'] as Map<String, dynamic>? ?? const {};
    final restoredAnchors = rawAnchors.map(
      (k, v) => MapEntry<String, String>(k, v.toString()),
    );

    final stats = computeDailyStats(restoredDaily);
    state = state.copyWith(
      progressByKey: restoredProgress,
      dailyCountsByDate: restoredDaily,
      examProgressById: restoredExams,
      morphemeAnchorByKey: restoredAnchors,
      todayReviewedCount: stats.todayCount,
      streakDays: stats.streakDays,
      weeklyReviewCounts: stats.weeklyCounts,
    );

    if (_repo != null) {
      await _repo!.clearAllUserData();
      for (final p in restoredProgress.values) {
        await _repo!.saveProgress(p);
      }
      await _repo!.saveDailyReviewCounts(restoredDaily);
      await _repo!.saveExamProgress(restoredExams);
      await _repo!.saveMorphemeAnchors(restoredAnchors);
    }
    return true;
  }

  /// Developer Mode helper: sets today's reviewed word count directly.
  void devSetTodayReviewedCount(int count) {
    final safe = count.clamp(0, 200);
    final todayKey = formatLocalDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyCountsByDate);
    if (safe == 0) {
      nextDaily.remove(todayKey);
    } else {
      nextDaily[todayKey] = safe;
    }
    final stats = computeDailyStats(nextDaily);
    state = state.copyWith(
      dailyCountsByDate: nextDaily,
      todayReviewedCount: stats.todayCount,
      streakDays: stats.streakDays,
      weeklyReviewCounts: stats.weeklyCounts,
    );
    unawaited(_repo?.saveDailyReviewCounts(nextDaily));
  }

  /// Developer Mode helper: seeds consecutive study days ending today.
  void devSeedStreakDays(int days) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rng = math.Random(1222 + days);
    final nextDaily = Map<String, int>.from(state.dailyCountsByDate);
    for (var i = 0; i < days; i++) {
      final d = today.subtract(Duration(days: i));
      nextDaily[formatLocalDateKey(d)] = 8 + rng.nextInt(28);
    }
    final stats = computeDailyStats(nextDaily);
    state = state.copyWith(
      dailyCountsByDate: nextDaily,
      todayReviewedCount: stats.todayCount,
      streakDays: stats.streakDays,
      weeklyReviewCounts: stats.weeklyCounts,
    );
    unawaited(_repo?.saveDailyReviewCounts(nextDaily));
  }

  /// Developer Mode helper: marks sample learned/starred words and starred exams.
  void devSeedSampleProgress({
    int learnedCount = 0,
    int starredCount = 0,
    int starredExams = 0,
  }) {
    final now = DateTime.now().toUtc();
    final nextWords = Map<String, WordProgress>.from(state.progressByKey);
    final core = state.coreGsatWords;

    if (learnedCount > 0 && core.isNotEmpty) {
      for (final w in core.take(learnedCount)) {
        final cur = nextWords[w.wordKey] ?? WordProgress(wordKey: w.wordKey);
        final updated = cur.copyWith(
          status: WordLearningStatus.learned,
          knownCount: math.max(1, cur.knownCount),
          learnedAt: cur.learnedAt ?? now,
          updatedAt: now,
        );
        nextWords[w.wordKey] = updated;
        unawaited(_repo?.saveProgress(updated));
      }
    }

    if (starredCount > 0 && core.isNotEmpty) {
      final shuffled = List<VocabWord>.from(core)..shuffle(math.Random(1222));
      for (final w in shuffled.take(starredCount)) {
        final cur = nextWords[w.wordKey] ?? WordProgress(wordKey: w.wordKey);
        final updated = cur.copyWith(
          isStarred: true,
          starredAt: cur.starredAt ?? now,
          updatedAt: now,
        );
        nextWords[w.wordKey] = updated;
        unawaited(_repo?.saveProgress(updated));
      }
    }

    final nextExams =
        Map<String, ExamQuestionProgress>.from(state.examProgressById);
    if (starredExams > 0) {
      final allExams = state.allUniqueExamQuestions;
      for (final q in allExams.take(starredExams)) {
        final cur = nextExams[q.examId] ?? ExamQuestionProgress(examId: q.examId);
        nextExams[q.examId] = cur.copyWith(isStarred: true, updatedAt: now);
      }
      unawaited(_repo?.saveExamProgress(nextExams));
    }

    state = state.copyWith(
      progressByKey: nextWords,
      examProgressById: nextExams,
    );
  }

  /// Toggles the orthogonal Starred (重點) flag for [wordKey].
  void toggleStar(String wordKey) {
    final current = state.progressFor(wordKey);
    final now = DateTime.now().toUtc();
    final updated = current.copyWith(
      isStarred: !current.isStarred,
      starredAt: !current.isStarred ? now : current.starredAt,
      updatedAt: now,
    );
    final nextMap = Map<String, WordProgress>.from(state.progressByKey)
      ..[wordKey] = updated;
    state = state.copyWith(progressByKey: nextMap);
    unawaited(_repo?.saveProgress(updated));
  }

  /// Exports a full user progress backup payload (words, daily counts, exams, anchors).
  Map<String, dynamic> exportProgressBackupJson() {
    return <String, dynamic>{
      'app': 'GXTRO Vocallow',
      'bundle_id': 'com.gxtro.vocallow',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'progress': state.progressByKey.values
          .map((p) => p.toSnapshotJson())
          .toList(growable: false),
      'dailyCountsByDate': state.dailyCountsByDate,
      'examProgressById': state.examProgressById.map(
        (k, v) => MapEntry<String, dynamic>(k, v.toJson()),
      ),
      'morphemeAnchorByKey': state.morphemeAnchorByKey,
    };
  }

  /// Restores user progress from an exported backup JSON map.
  Future<({int wordCount, int examCount})> restoreProgressBackup(
    Map<String, dynamic> decoded,
  ) async {
    final restoredProgress = <String, WordProgress>{};
    final rawList = decoded['progress'];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          final wp = WordProgress.fromSnapshotJson(item);
          if (wp.wordKey.isNotEmpty) {
            restoredProgress[wp.wordKey] = wp;
          }
        }
      }
    }
    final rawMap = decoded['progressByKey'];
    if (restoredProgress.isEmpty && rawMap is Map<String, dynamic>) {
      for (final entry in rawMap.entries) {
        if (entry.value is Map<String, dynamic>) {
          restoredProgress[entry.key] =
              WordProgress.fromJson(entry.value as Map<String, dynamic>);
        }
      }
    }

    final rawDaily =
        decoded['dailyCountsByDate'] as Map<String, dynamic>? ?? const {};
    final restoredDaily = rawDaily.map(
      (k, v) => MapEntry<String, int>(k, (v as num?)?.toInt() ?? 0),
    );

    final rawExams =
        decoded['examProgressById'] as Map<String, dynamic>? ?? const {};
    final restoredExams = <String, ExamQuestionProgress>{};
    for (final entry in rawExams.entries) {
      if (entry.value is Map<String, dynamic>) {
        restoredExams[entry.key] = ExamQuestionProgress.fromJson(
          entry.key,
          entry.value as Map<String, dynamic>,
        );
      }
    }

    final rawAnchors =
        decoded['morphemeAnchorByKey'] as Map<String, dynamic>? ?? const {};
    final restoredAnchors = rawAnchors.map(
      (k, v) => MapEntry<String, String>(k, v.toString()),
    );

    final stats = computeDailyStats(restoredDaily);
    state = state.copyWith(
      progressByKey: restoredProgress,
      dailyCountsByDate: restoredDaily,
      examProgressById: restoredExams,
      morphemeAnchorByKey: restoredAnchors,
      todayReviewedCount: stats.todayCount,
      streakDays: stats.streakDays,
      weeklyReviewCounts: stats.weeklyCounts,
    );

    if (_repo != null) {
      await _repo!.clearAllUserData();
      for (final p in restoredProgress.values) {
        await _repo!.saveProgress(p);
      }
      await _repo!.saveDailyReviewCounts(restoredDaily);
      await _repo!.saveExamProgress(restoredExams);
    }

    return (
      wordCount: restoredProgress.length,
      examCount: restoredExams.length,
    );
  }

  /// Losslessly upserts imported custom words by [wordKey], preserving all
  /// existing `progressByKey` entries.
  int upsertImportedWords(List<VocabWord> imported) {
    if (imported.isEmpty) return 0;
    final byKey = <String, VocabWord>{
      for (final w in state.words) w.wordKey: w,
    };
    for (final w in imported) {
      byKey[w.wordKey] = w;
    }
    state = state.copyWith(
      words: byKey.values.toList(growable: false),
      vocabPackTitle: '大考中心 111 詞彙表 + 自訂匯入',
    );
    return imported.length;
  }

  /// Orders candidates by smart review priority:
  /// 1. Learning (due) -> 2. Learned (due) -> 3. Unlearned past-exam words ->
  /// 4. Other unlearned words -> 5. Fallback learned words.
  /// When [shuffleNew] is true, buckets 3 and 4 are shuffled instead of A-Z.
  List<VocabWord> _orderStudyDeck(
    List<VocabWord> candidates, {
    required bool shuffleNew,
    bool prioritizeHighFreq = false,
    int? seed,
  }) {
    final now = DateTime.now().toUtc();
    final dueLearning = <VocabWord>[];
    final dueLearned = <VocabWord>[];
    final newExamWords = <VocabWord>[];
    final newOtherWords = <VocabWord>[];
    final fallback = <VocabWord>[];

    bool isLv3To6Exam(VocabWord w) =>
        w.gsatLevel >= 3 && w.gsatLevel <= 6 && w.examQuestions.isNotEmpty;

    for (final w in candidates) {
      final p = state.progressFor(w.wordKey);
      final isDue = p.dueAt != null && !p.dueAt!.toUtc().isAfter(now);
      if (p.status == WordLearningStatus.learning && isDue) {
        dueLearning.add(w);
      } else if (p.status == WordLearningStatus.learned && isDue) {
        dueLearned.add(w);
      } else if (p.status == WordLearningStatus.newWord) {
        if (w.examQuestions.isNotEmpty) {
          newExamWords.add(w);
        } else {
          newOtherWords.add(w);
        }
      } else {
        fallback.add(w);
      }
    }

    if (prioritizeHighFreq) {
      int compareExamPriority(VocabWord a, VocabWord b) {
        final aHigh = isLv3To6Exam(a) ? 1 : 0;
        final bHigh = isLv3To6Exam(b) ? 1 : 0;
        if (aHigh != bHigh) return bHigh.compareTo(aHigh);
        return b.examQuestions.length.compareTo(a.examQuestions.length);
      }

      dueLearning.sort(compareExamPriority);
      dueLearned.sort(compareExamPriority);
    }

    if (shuffleNew) {
      final rng = math.Random(seed);
      newExamWords.shuffle(rng);
      if (prioritizeHighFreq) {
        newExamWords.sort((a, b) {
          final aHigh = isLv3To6Exam(a) ? 1 : 0;
          final bHigh = isLv3To6Exam(b) ? 1 : 0;
          if (aHigh != bHigh) return bHigh.compareTo(aHigh);
          return b.examQuestions.length.compareTo(a.examQuestions.length);
        });
      }
      newOtherWords.shuffle(rng);
    } else {
      newExamWords.sort((a, b) {
        if (prioritizeHighFreq) {
          final aHigh = isLv3To6Exam(a) ? 1 : 0;
          final bHigh = isLv3To6Exam(b) ? 1 : 0;
          if (aHigh != bHigh) return bHigh.compareTo(aHigh);
          final c = b.examQuestions.length.compareTo(a.examQuestions.length);
          if (c != 0) return c;
        }
        return a.word.toLowerCase().compareTo(b.word.toLowerCase());
      });
      newOtherWords
          .sort((a, b) => a.word.toLowerCase().compareTo(b.word.toLowerCase()));
    }

    return <VocabWord>[
      ...dueLearning,
      ...dueLearned,
      ...newExamWords,
      ...newOtherWords,
      ...fallback,
    ];
  }

  /// Builds the Daily Mix deck (due learning/learned first, then past-exam & shuffled new words)
  /// filtered by the user's selected [AppSettings.dailyMixLevels].
  ReviewDeckRequest buildDailyMixDeck({int limit = 20, int? seed}) {
    final settings = _ref.read(appSettingsProvider);
    final allowedLevels = settings.dailyMixLevels;
    final filteredCore = state.coreGsatWords
        .where((w) => allowedLevels.contains(w.gsatLevel))
        .toList();
    final ordered = _orderStudyDeck(
      filteredCore.isNotEmpty ? filteredCore : state.coreGsatWords,
      shuffleNew: settings.shuffleNewWords,
      prioritizeHighFreq: settings.prioritizeHighFreq,
      seed: seed,
    ).take(limit).toList(growable: false);

    final sortedLevels = allowedLevels.toList()..sort();
    final title = sortedLevels.length == 6
        ? '今日混合複習'
        : '今日複習 Lv.${sortedLevels.join(',')}';

    return ReviewDeckRequest(
      title: title,
      deckType: StudyDeckType.dailyMix,
      wordKeys: ordered.map((w) => w.wordKey).toList(growable: false),
    );
  }

  ReviewDeckRequest buildStarredDeck() {
    final starred = state.words
        .where((w) => state.progressFor(w.wordKey).isStarred)
        .toList()
      ..sort(
        (a, b) => state
            .progressFor(b.wordKey)
            .unknownCount
            .compareTo(state.progressFor(a.wordKey).unknownCount),
      );
    return ReviewDeckRequest(
      title: '重點單字專攻',
      deckType: StudyDeckType.starred,
      wordKeys: starred.map((w) => w.wordKey).toList(growable: false),
    );
  }

  ReviewDeckRequest buildUnlearnedDeck({int? seed}) {
    final settings = _ref.read(appSettingsProvider);
    final allowedLevels = settings.dailyMixLevels;
    final unlearned = state.coreGsatWords
        .where(
          (w) =>
              allowedLevels.contains(w.gsatLevel) &&
              state.progressFor(w.wordKey).status != WordLearningStatus.learned,
        )
        .toList();
    final ordered = _orderStudyDeck(
      unlearned,
      shuffleNew: settings.shuffleNewWords,
      prioritizeHighFreq: settings.prioritizeHighFreq,
      seed: seed,
    );
    return ReviewDeckRequest(
      title: '未學與待加強',
      deckType: StudyDeckType.customFilter,
      wordKeys: ordered.map((w) => w.wordKey).toList(growable: false),
    );
  }

  /// Builds a review deck of Lv.3–6 words that appeared in 106–115 GSAT exam options.
  ReviewDeckRequest buildHighFreqDeck({int? seed}) {
    final settings = _ref.read(appSettingsProvider);
    final ordered = _orderStudyDeck(
      state.highFreqWords,
      shuffleNew: settings.shuffleNewWords,
      prioritizeHighFreq: true,
      seed: seed,
    );
    return ReviewDeckRequest(
      title: '歷屆高頻衝刺',
      deckType: StudyDeckType.customFilter,
      wordKeys: ordered.map((w) => w.wordKey).toList(growable: false),
    );
  }

  ReviewDeckRequest buildLevelDeck(int level, {int? seed}) {
    final settings = _ref.read(appSettingsProvider);
    final levelWords = state.wordsForLevel(level);
    final now = DateTime.now().toUtc();
    final actionable = levelWords.where((w) {
      final p = state.progressFor(w.wordKey);
      if (p.status == WordLearningStatus.newWord) return true;
      return p.dueAt == null || !p.dueAt!.toUtc().isAfter(now);
    }).toList();
    final ordered = _orderStudyDeck(
      actionable.isNotEmpty ? actionable : levelWords,
      shuffleNew: settings.shuffleNewWords,
      prioritizeHighFreq: settings.prioritizeHighFreq,
      seed: seed,
    );
    return ReviewDeckRequest(
      title: '學測 Level $level',
      deckType: StudyDeckType.gsatLevel,
      wordKeys: ordered.map((w) => w.wordKey).toList(growable: false),
    );
  }

  ReviewDeckRequest buildMorphemeDeck(
    String morphemeKey, {
    bool unlearnedOnly = false,
  }) {
    final m = state.morphemeByKey(morphemeKey);
    var list = state.wordsForMorpheme(morphemeKey);
    if (unlearnedOnly) {
      list = list
          .where(
            (w) =>
                state.progressFor(w.wordKey).status !=
                WordLearningStatus.learned,
          )
          .toList();
    }
    return ReviewDeckRequest(
      title: m != null ? '字族 ${m.canonicalForm}' : '字首字根家族',
      deckType: StudyDeckType.morpheme,
      wordKeys: list.map((w) => w.wordKey).toList(growable: false),
    );
  }

  ReviewDeckRequest buildAppendixDeck(AppendixCategory category) {
    final list = state.wordsForAppendix(category);
    return ReviewDeckRequest(
      title: '附錄：${category.labelZh}',
      deckType: StudyDeckType.appendix,
      wordKeys: list.map((w) => w.wordKey).toList(growable: false),
    );
  }

  /// Builds a swipe review deck for a user-created custom word list.
  /// Shares the exact same FSRS progress records as the official vocabulary.
  ReviewDeckRequest buildCustomListDeck(
    WordListModel list, {
    int? seed,
    bool chineseFront = false,
  }) {
    final validKeys = <String>[];
    final words = <VocabWord>[];
    for (final wk in list.wordKeys) {
      final w = state.wordByKey(wk);
      if (w != null) {
        validKeys.add(wk);
        words.add(w);
      }
    }
    final settings = _ref.read(appSettingsProvider);
    final ordered = _orderStudyDeck(
      words,
      shuffleNew: settings.shuffleNewWords,
      prioritizeHighFreq: settings.prioritizeHighFreq,
      seed: seed,
    );
    return ReviewDeckRequest(
      title: list.name,
      deckType: StudyDeckType.customList,
      wordKeys: ordered.map((w) => w.wordKey).toList(growable: false),
      listId: list.id,
      chineseFront: chineseFront,
    );
  }
}

final vocabStoreProvider =
    StateNotifierProvider<VocabStoreNotifier, VocabStoreState>(
  (ref) => VocabStoreNotifier(ref),
);

/// Manages user-created custom vocabulary lists (MVP).
/// Persists to Drift SQLite on mobile/desktop and localStorage on Web.
/// Never modifies official vocabulary or FSRS progress.
class WordListsNotifier extends StateNotifier<List<WordListModel>> {
  WordListsNotifier({VocabRepository? repository, bool autoLoad = true})
      : _repository = repository,
        super(const <WordListModel>[]) {
    if (autoLoad) {
      _hydrate();
    }
  }

  VocabRepository? _repository;

  Future<void> _hydrate() async {
    try {
      _repository ??= await VocabRepository.openIfSupported();
      if (_repository == null || !mounted) return;
      final loaded = await _repository!.loadWordLists();
      if (!mounted) return;
      state = loaded;
    } catch (_) {
      // Keep empty in-memory list gracefully on error.
    }
  }

  String _sanitizeName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length > WordListModel.maxNameLength) {
      return trimmed.substring(0, WordListModel.maxNameLength);
    }
    return trimmed;
  }

  String _generateId() {
    final ts = DateTime.now().microsecondsSinceEpoch;
    final rand = math.Random().nextInt(0xFFFF).toRadixString(16);
    return 'list_${ts}_$rand';
  }

  /// Creates a new custom list. Returns the created model, or null if name is empty.
  Future<WordListModel?> createList(
    String rawName, {
    String? initialWordKey,
  }) async {
    final name = _sanitizeName(rawName);
    if (name.isEmpty) return null;
    final model = WordListModel(
      id: _generateId(),
      name: name,
      createdAt: DateTime.now(),
      wordKeys: initialWordKey != null && initialWordKey.isNotEmpty
          ? <String>[initialWordKey]
          : const <String>[],
    );
    state = <WordListModel>[...state, model];
    await _repository?.createWordList(model);
    return model;
  }

  Future<void> renameList(String listId, String rawName) async {
    final name = _sanitizeName(rawName);
    if (name.isEmpty) return;
    state = state
        .map((l) => l.id == listId ? l.copyWith(name: name) : l)
        .toList(growable: false);
    await _repository?.renameWordList(listId, name);
  }

  /// Deletes the list and its memberships without affecting official words or FSRS progress.
  Future<void> deleteList(String listId) async {
    state = state.where((l) => l.id != listId).toList(growable: false);
    await _repository?.deleteWordList(listId);
  }

  /// Restores a previously deleted [list] back at [index] (clamped to bounds).
  Future<void> restoreListAt(WordListModel list, int index) async {
    if (state.any((l) => l.id == list.id)) return;
    final next = List<WordListModel>.from(state);
    final targetIdx = index.clamp(0, next.length);
    next.insert(targetIdx, list);
    state = next;
    await _repository?.saveWordLists(next);
  }

  /// Creates a new custom list populated with a batch of unique [wordKeys].
  /// Returns the created model, or null if [rawName] is empty.
  Future<WordListModel?> createListWithWords(
    String rawName,
    Iterable<String> wordKeys,
  ) async {
    final name = _sanitizeName(rawName);
    if (name.isEmpty) return null;
    final seen = <String>{};
    final uniqueKeys = <String>[];
    for (final k in wordKeys) {
      final trimmed = k.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        uniqueKeys.add(trimmed);
      }
    }
    final model = WordListModel(
      id: _generateId(),
      name: name,
      createdAt: DateTime.now(),
      wordKeys: uniqueKeys,
    );
    state = <WordListModel>[...state, model];
    await _repository?.createWordList(model);
    return model;
  }

  Future<void> addWord(String listId, String wordKey) async {
    if (wordKey.isEmpty) return;
    var changed = false;
    state = state.map((l) {
      if (l.id != listId || l.wordKeys.contains(wordKey)) return l;
      changed = true;
      return l.copyWith(wordKeys: <String>[...l.wordKeys, wordKey]);
    }).toList(growable: false);
    if (changed) {
      await _repository?.addWordToList(listId, wordKey);
    }
  }

  /// Adds multiple [wordKeys] into [listId] in a single atomic batch, skipping
  /// duplicates already present in the list. Returns the number of newly added words.
  Future<int> addWords(String listId, Iterable<String> wordKeys) async {
    var addedCount = 0;
    state = state.map((l) {
      if (l.id != listId) return l;
      final existing = l.wordKeys.toSet();
      final toAdd = <String>[];
      for (final raw in wordKeys) {
        final k = raw.trim();
        if (k.isNotEmpty && existing.add(k)) {
          toAdd.add(k);
        }
      }
      if (toAdd.isEmpty) return l;
      addedCount = toAdd.length;
      return l.copyWith(wordKeys: <String>[...l.wordKeys, ...toAdd]);
    }).toList(growable: false);
    if (addedCount > 0) {
      await _repository?.saveWordLists(state);
    }
    return addedCount;
  }

  Future<void> removeWord(String listId, String wordKey) async {
    var changed = false;
    state = state.map((l) {
      if (l.id != listId || !l.wordKeys.contains(wordKey)) return l;
      changed = true;
      return l.copyWith(
        wordKeys: l.wordKeys.where((k) => k != wordKey).toList(growable: false),
      );
    }).toList(growable: false);
    if (changed) {
      await _repository?.removeWordFromList(listId, wordKey);
    }
  }

  /// Restores a previously removed word back at [index] (clamped to bounds).
  Future<void> restoreWordAt(String listId, String wordKey, int index) async {
    if (wordKey.isEmpty) return;
    var changed = false;
    state = state.map((l) {
      if (l.id != listId || l.wordKeys.contains(wordKey)) return l;
      changed = true;
      final next = List<String>.from(l.wordKeys);
      final targetIdx = index.clamp(0, next.length);
      next.insert(targetIdx, wordKey);
      return l.copyWith(wordKeys: next);
    }).toList(growable: false);
    if (changed) {
      await _repository?.saveWordLists(state);
    }
  }

  /// Merges custom lists restored from a progress backup JSON file.
  /// Existing lists with the same [id] receive any missing words without
  /// overwriting existing membership. Returns the count of lists restored/merged.
  Future<int> mergeImportedLists(List<dynamic> rawLists) async {
    if (rawLists.isEmpty) return 0;
    final current = List<WordListModel>.from(state);
    var touched = 0;

    for (final item in rawLists) {
      if (item is! Map<String, dynamic>) continue;
      final incoming = WordListModel.fromJson(item);
      final name = _sanitizeName(incoming.name);
      if (name.isEmpty) continue;
      final existingIdx = current.indexWhere((l) => l.id == incoming.id);
      if (existingIdx >= 0) {
        final existing = current[existingIdx];
        final mergedKeys = <String>[
          ...existing.wordKeys,
          ...incoming.wordKeys.where((k) => !existing.wordKeys.contains(k)),
        ];
        if (mergedKeys.length != existing.wordKeys.length) {
          current[existingIdx] = existing.copyWith(wordKeys: mergedKeys);
          touched++;
        }
      } else {
        current.add(incoming.copyWith(name: name));
        touched++;
      }
    }

    if (touched > 0) {
      state = current;
      await _repository?.saveWordLists(current);
    }
    return touched;
  }

  Future<void> toggleWord(String listId, String wordKey) async {
    final target = state.where((l) => l.id == listId).firstOrNull;
    if (target == null) return;
    if (target.contains(wordKey)) {
      await removeWord(listId, wordKey);
    } else {
      await addWord(listId, wordKey);
    }
  }

  /// Moves a custom list from [oldIndex] to [newIndex] and persists order.
  Future<void> reorderLists(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= state.length) return;
    if (newIndex < 0 || newIndex >= state.length) return;
    final next = List<WordListModel>.from(state);
    final moved = next.removeAt(oldIndex);
    next.insert(newIndex, moved);
    state = next;
    await _repository?.saveWordLists(next);
  }

  /// Moves a word inside [listId] from [oldIndex] to [newIndex] and persists order.
  Future<void> reorderWord(String listId, int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    var changed = false;
    state = state.map((l) {
      if (l.id != listId) return l;
      if (oldIndex < 0 || oldIndex >= l.wordKeys.length) return l;
      if (newIndex < 0 || newIndex >= l.wordKeys.length) return l;
      final nextKeys = List<String>.from(l.wordKeys);
      final moved = nextKeys.removeAt(oldIndex);
      nextKeys.insert(newIndex, moved);
      changed = true;
      return l.copyWith(wordKeys: nextKeys);
    }).toList(growable: false);
    if (changed) {
      await _repository?.saveWordLists(state);
    }
  }

  /// Returns all lists that currently contain [wordKey].
  List<WordListModel> listsContaining(String wordKey) {
    return state.where((l) => l.contains(wordKey)).toList(growable: false);
  }

  /// Returns a single list by [listId], or null if deleted/missing.
  WordListModel? byId(String listId) {
    for (final l in state) {
      if (l.id == listId) return l;
    }
    return null;
  }
}

final wordListsProvider =
    StateNotifierProvider<WordListsNotifier, List<WordListModel>>(
  (ref) => WordListsNotifier(),
);

/// Loads 106–115 GSAT post-Q10 passages (Cloze + Fill-in-the-Blank) from static asset.
final examPassagesProvider = FutureProvider<List<ExamPassage>>((ref) async {
  final raw = await rootBundle.loadString('assets/db/gsat_passages.json');
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final list = decoded['passages'] as List<dynamic>? ?? const <dynamic>[];
  return list
      .whereType<Map<String, dynamic>>()
      .map(ExamPassage.fromJson)
      .toList(growable: false);
});
