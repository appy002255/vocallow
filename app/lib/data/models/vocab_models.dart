import 'package:flutter/foundation.dart';

/// Learning status aligned 1:1 with user_word_progress.status.
enum WordLearningStatus {
  newWord('new', '未學'),
  learning('learning', '學習中'),
  learned('learned', '已學過');

  const WordLearningStatus(this.dbValue, this.labelZh);

  final String dbValue;
  final String labelZh;

  static WordLearningStatus fromDb(String value) {
    switch (value) {
      case 'learning':
        return WordLearningStatus.learning;
      case 'learned':
        return WordLearningStatus.learned;
      case 'new':
      default:
        return WordLearningStatus.newWord;
    }
  }
}

/// Morpheme type aligned with morphemes.type.
enum MorphemeType {
  prefix('prefix', '字首'),
  root('root', '字根'),
  suffix('suffix', '字尾');

  const MorphemeType(this.dbValue, this.labelZh);

  final String dbValue;
  final String labelZh;

  static MorphemeType fromDb(String value) {
    switch (value) {
      case 'prefix':
        return MorphemeType.prefix;
      case 'suffix':
        return MorphemeType.suffix;
      case 'root':
      default:
        return MorphemeType.root;
    }
  }
}

/// Complete 9 CEEC 111 Appendix categories aligned with words.appendix_category.
enum AppendixCategory {
  numbers('numbers', '數字與序數', '基數、序數與倍數拼字'),
  weekdays('weekdays', '星期', '星期一至星期日速查'),
  months('months', '月份', '一月至十二月與縮寫'),
  seasons('seasons', '四季', '春夏秋冬季節詞彙'),
  countriesRegions('countries_regions', '國家與地區', '國名、地區與形容詞'),
  continents('continents', '七大洲名', '世界各大洲標準拼法'),
  oceans('oceans', '海洋與地理', '五大洋與重要水域'),
  religions('religions', '宗教與文化', '常見宗教與文化名詞'),
  posTerms('pos_terms', '詞類縮寫表', '大考中心詞性縮寫對照');

  const AppendixCategory(this.dbValue, this.labelZh, this.subtitleZh);

  final String dbValue;
  final String labelZh;
  final String subtitleZh;

  static AppendixCategory? fromDb(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final item in AppendixCategory.values) {
      if (item.dbValue == value) return item;
    }
    return null;
  }
}

/// Phonetic display format preference.
enum PhoneticNotation {
  kk('KK'),
  ipa('IPA');

  const PhoneticNotation(this.label);

  final String label;
}

/// Theme mode preference.
enum VocallowThemePreference {
  system('跟隨系統'),
  light('棉花糖晨光'),
  dark('烤棉花糖可可夜'),
  studioLight('銀白玻璃'),
  studioDark('黑曜玻璃');

  const VocallowThemePreference(this.labelZh);

  final String labelZh;
}

/// Deck modes aligned with study_sessions.deck_type.
enum StudyDeckType {
  dailyMix('daily_mix', '今日混合複習'),
  gsatLevel('gsat_level', '學測級數專練'),
  morpheme('morpheme', '字首字根家族'),
  starred('starred', '重點單字'),
  learnedReview('learned_review', '已學過抽考'),
  appendix('appendix', '附錄專區'),
  customFilter('custom_filter', '篩選清單練習'),
  customList('custom_list', '自訂清單');

  const StudyDeckType(this.dbValue, this.labelZh);

  final String dbValue;
  final String labelZh;
}

/// Parenthetical derived form (e.g. agree(ment) -> agreement, n.).
@immutable
class DerivedForm {
  const DerivedForm({
    required this.word,
    required this.pos,
  });

  final String word;
  final String pos;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'word': word,
        'pos': pos,
      };

  factory DerivedForm.fromJson(Map<String, dynamic> json) {
    return DerivedForm(
      word: (json['word'] as String? ?? '').trim(),
      pos: (json['pos'] as String? ?? '').trim(),
    );
  }
}

/// Morpheme master entry (prefix / root / suffix).
@immutable
class MorphemeItem {
  const MorphemeItem({
    required this.morphemeKey,
    required this.type,
    required this.canonicalForm,
    required this.meaningZh,
    this.variants = const <String>[],
    this.meaningEn,
    this.origin,
    this.memoryTip,
    this.wordCount = 0,
  });

  final String morphemeKey;
  final MorphemeType type;
  final String canonicalForm;
  final List<String> variants;
  final String meaningZh;
  final String? meaningEn;
  final String? origin;
  final String? memoryTip;
  final int wordCount;
}

/// Join link between a word and one of its morpheme chips, with exact highlight span.
@immutable
class WordMorphemeChip {
  const WordMorphemeChip({
    required this.morphemeKey,
    required this.type,
    required this.canonicalForm,
    required this.meaningZh,
    required this.matchedSurface,
    required this.orderIndex,
    this.spanStart,
    this.spanEnd,
  });

  final String morphemeKey;
  final MorphemeType type;
  final String canonicalForm;
  final String meaningZh;
  final String matchedSurface;
  final int orderIndex;
  final int? spanStart;
  final int? spanEnd;
}

/// Single option (A/B/C/D) inside an official CEEC GSAT past exam question.
@immutable
class ExamOption {
  const ExamOption({
    required this.label,
    required this.word,
  });

  final String label;
  final String word;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'label': label,
        'word': word,
      };

  factory ExamOption.fromJson(Map<String, dynamic> json) {
    return ExamOption(
      label: (json['label'] as String? ?? '').trim(),
      word: (json['word'] as String? ?? '').trim(),
    );
  }
}

/// Official CEEC GSAT past exam question linked to a vocabulary word.
@immutable
class ExamQuestion {
  const ExamQuestion({
    required this.examYear,
    required this.section,
    required this.questionNo,
    required this.role,
    required this.targetSurface,
    required this.stemEn,
    required this.options,
    required this.answerLabel,
    this.explanationZh = '',
  });

  final int examYear;
  final String section;
  final int questionNo;
  /// 'answer' | 'option' | 'stem'
  final String role;
  final String targetSurface;
  final String stemEn;
  final List<ExamOption> options;
  final String answerLabel;
  final String explanationZh;

  String get examId => '${examYear}_${section}_$questionNo';

  String get shortLabel => '$examYear 學測第 $questionNo 題';
}

/// User-persisted bookmark, archive, and practice stats for an [ExamQuestion].
@immutable
class ExamQuestionProgress {
  const ExamQuestionProgress({
    required this.examId,
    this.isStarred = false,
    this.isArchived = false,
    this.attempts = 0,
    this.correctCount = 0,
    this.updatedAt,
  });

  final String examId;
  final bool isStarred;
  final bool isArchived;
  final int attempts;
  final int correctCount;
  final DateTime? updatedAt;

  ExamQuestionProgress copyWith({
    bool? isStarred,
    bool? isArchived,
    int? attempts,
    int? correctCount,
    DateTime? updatedAt,
  }) {
    return ExamQuestionProgress(
      examId: examId,
      isStarred: isStarred ?? this.isStarred,
      isArchived: isArchived ?? this.isArchived,
      attempts: attempts ?? this.attempts,
      correctCount: correctCount ?? this.correctCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (isStarred) 'st': true,
        if (isArchived) 'ar': true,
        if (attempts > 0) 'at': attempts,
        if (correctCount > 0) 'cc': correctCount,
        if (updatedAt != null) 'ua': updatedAt!.millisecondsSinceEpoch,
      };

  factory ExamQuestionProgress.fromJson(
    String examId,
    Map<String, dynamic> j,
  ) {
    final ua = j['ua'];
    return ExamQuestionProgress(
      examId: examId,
      isStarred: j['st'] == true,
      isArchived: j['ar'] == true,
      attempts: (j['at'] as num?)?.toInt() ?? 0,
      correctCount: (j['cc'] as num?)?.toInt() ?? 0,
      updatedAt:
          ua is num ? DateTime.fromMillisecondsSinceEpoch(ua.toInt()) : null,
    );
  }
}

/// Core CEEC 111 vocabulary entry with structured compound headword fields.
@immutable
class VocabWord {
  const VocabWord({
    required this.wordKey,
    required this.rawHeadword,
    required this.word,
    required this.pos,
    required this.zhMeaning,
    required this.gsatLevel,
    this.enDefinition,
    this.appendixCategory,
    this.ipa,
    this.kkPhonetic,
    this.ttsText,
    this.variants = const <String>[],
    this.derivedForms = const <DerivedForm>[],
    this.inflections = const <String>[],
    this.exampleEn,
    this.exampleZh,
    this.rootBreakdown,
    this.synonyms = const <String>[],
    this.notes,
    this.frequencyRank = 99999,
    this.morphemes = const <WordMorphemeChip>[],
    this.examQuestions = const <ExamQuestion>[],
  });

  final String wordKey;
  final String rawHeadword;
  final String word;
  final String pos;
  final String zhMeaning;
  final String? enDefinition;
  final int gsatLevel;
  final AppendixCategory? appendixCategory;
  final String? ipa;
  final String? kkPhonetic;
  final String? ttsText;
  final List<String> variants;
  final List<DerivedForm> derivedForms;
  final List<String> inflections;
  final String? exampleEn;
  final String? exampleZh;
  final String? rootBreakdown;
  final List<String> synonyms;
  final String? notes;
  final int frequencyRank;
  final List<WordMorphemeChip> morphemes;
  final List<ExamQuestion> examQuestions;

  /// Effective text fed into offline TTS (prioritizes [ttsText] over [word]).
  String get effectiveTtsText =>
      (ttsText != null && ttsText!.trim().isNotEmpty) ? ttsText!.trim() : word;

  /// Returns phonetic string according to user preference with graceful fallback.
  String? phoneticFor(PhoneticNotation notation) {
    if (notation == PhoneticNotation.kk) {
      return kkPhonetic ?? ipa;
    }
    return ipa ?? kkPhonetic;
  }

  /// Splits multi-POS strings like `v./(n.)` into clean tags.
  List<String> get posTags => pos
      .split('/')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList(growable: false);

  /// Whether this headword is an inline plural form such as `chopstick(s)`.
  bool get hasInlinePluralSuffix => rawHeadword.endsWith('(s)');

  /// All surface tokens that should be highlighted inside [exampleEn].
  List<String> get highlightTargets {
    final targets = <String>{word};
    targets.addAll(variants);
    targets.addAll(inflections);
    for (final derived in derivedForms) {
      if (derived.word.isNotEmpty) {
        targets.add(derived.word);
      }
    }
    // Common regular inflections for verbs/nouns so example highlighting is reliable.
    final base = word.toLowerCase();
    if (base.length >= 3 && !base.contains(' ')) {
      targets.add('${base}s');
      targets.add('${base}es');
      targets.add('${base}ed');
      targets.add('${base}ing');
      if (base.endsWith('e')) {
        targets.add('${base}d');
        targets.add('${base.substring(0, base.length - 1)}ing');
      }
    }
    final sorted = targets.where((t) => t.trim().isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return sorted;
  }
}

/// User progress snapshot bound to stable [wordKey].
@immutable
class WordProgress {
  const WordProgress({
    required this.wordKey,
    this.status = WordLearningStatus.newWord,
    this.isStarred = false,
    this.knownCount = 0,
    this.unknownCount = 0,
    this.consecutiveKnown = 0,
    this.fsrsState = 0,
    this.fsrsStep,
    this.stability,
    this.difficulty,
    this.elapsedDays = 0,
    this.scheduledDays = 0,
    this.reps = 0,
    this.lapses = 0,
    this.dueAt,
    this.lastReviewedAt,
    this.learnedAt,
    this.starredAt,
    this.updatedAt,
  });

  final String wordKey;
  final WordLearningStatus status;
  final bool isStarred;
  final int knownCount;
  final int unknownCount;
  final int consecutiveKnown;

  /// 0 = App unreviewed sentinel (never pass 0 to dart-fsrs State.fromValue).
  /// 1 = learning, 2 = review, 3 = relearning.
  final int fsrsState;
  final int? fsrsStep;
  final double? stability;
  final double? difficulty;
  final int elapsedDays;
  final int scheduledDays;
  final int reps;
  final int lapses;
  final DateTime? dueAt;
  final DateTime? lastReviewedAt;
  final DateTime? learnedAt;
  final DateTime? starredAt;
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'wordKey': wordKey,
        'status': status.name,
        'isStarred': isStarred,
        'knownCount': knownCount,
        'unknownCount': unknownCount,
        'consecutiveKnown': consecutiveKnown,
        'fsrsState': fsrsState,
        'fsrsStep': fsrsStep,
        'stability': stability,
        'difficulty': difficulty,
        'elapsedDays': elapsedDays,
        'scheduledDays': scheduledDays,
        'reps': reps,
        'lapses': lapses,
        'dueAt': dueAt?.toIso8601String(),
        'lastReviewedAt': lastReviewedAt?.toIso8601String(),
        'learnedAt': learnedAt?.toIso8601String(),
        'starredAt': starredAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory WordProgress.fromJson(Map<String, dynamic> json) {
    DateTime? parseDt(dynamic v) =>
        v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;
    final statusName = json['status']?.toString();
    final status = WordLearningStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => WordLearningStatus.newWord,
    );
    return WordProgress(
      wordKey: json['wordKey']?.toString() ?? '',
      status: status,
      isStarred: json['isStarred'] == true,
      knownCount: (json['knownCount'] as num?)?.toInt() ?? 0,
      unknownCount: (json['unknownCount'] as num?)?.toInt() ?? 0,
      consecutiveKnown: (json['consecutiveKnown'] as num?)?.toInt() ?? 0,
      fsrsState: (json['fsrsState'] as num?)?.toInt() ?? 0,
      fsrsStep: (json['fsrsStep'] as num?)?.toInt(),
      stability: (json['stability'] as num?)?.toDouble(),
      difficulty: (json['difficulty'] as num?)?.toDouble(),
      elapsedDays: (json['elapsedDays'] as num?)?.toInt() ?? 0,
      scheduledDays: (json['scheduledDays'] as num?)?.toInt() ?? 0,
      reps: (json['reps'] as num?)?.toInt() ?? 0,
      lapses: (json['lapses'] as num?)?.toInt() ?? 0,
      dueAt: parseDt(json['dueAt']),
      lastReviewedAt: parseDt(json['lastReviewedAt']),
      learnedAt: parseDt(json['learnedAt']),
      starredAt: parseDt(json['starredAt']),
      updatedAt: parseDt(json['updatedAt']),
    );
  }

  WordProgress copyWith({
    WordLearningStatus? status,
    bool? isStarred,
    int? knownCount,
    int? unknownCount,
    int? consecutiveKnown,
    int? fsrsState,
    int? fsrsStep,
    bool clearFsrsStep = false,
    double? stability,
    bool clearStability = false,
    double? difficulty,
    bool clearDifficulty = false,
    int? elapsedDays,
    int? scheduledDays,
    int? reps,
    int? lapses,
    DateTime? dueAt,
    bool clearDueAt = false,
    DateTime? lastReviewedAt,
    DateTime? learnedAt,
    DateTime? starredAt,
    DateTime? updatedAt,
  }) {
    return WordProgress(
      wordKey: wordKey,
      status: status ?? this.status,
      isStarred: isStarred ?? this.isStarred,
      knownCount: knownCount ?? this.knownCount,
      unknownCount: unknownCount ?? this.unknownCount,
      consecutiveKnown: consecutiveKnown ?? this.consecutiveKnown,
      fsrsState: fsrsState ?? this.fsrsState,
      fsrsStep: clearFsrsStep ? null : (fsrsStep ?? this.fsrsStep),
      stability: clearStability ? null : (stability ?? this.stability),
      difficulty: clearDifficulty ? null : (difficulty ?? this.difficulty),
      elapsedDays: elapsedDays ?? this.elapsedDays,
      scheduledDays: scheduledDays ?? this.scheduledDays,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      learnedAt: learnedAt ?? this.learnedAt,
      starredAt: starredAt ?? this.starredAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toSnapshotJson() => <String, dynamic>{
        'word_key': wordKey,
        'status': status.dbValue,
        'is_starred': isStarred ? 1 : 0,
        'known_count': knownCount,
        'unknown_count': unknownCount,
        'consecutive_known': consecutiveKnown,
        'fsrs_state': fsrsState,
        'fsrs_step': fsrsStep,
        'stability': stability,
        'difficulty': difficulty,
        'elapsed_days': elapsedDays,
        'scheduled_days': scheduledDays,
        'reps': reps,
        'lapses': lapses,
        'due_at': dueAt?.millisecondsSinceEpoch,
        'last_reviewed_at': lastReviewedAt?.millisecondsSinceEpoch,
        'learned_at': learnedAt?.millisecondsSinceEpoch,
        'starred_at': starredAt?.millisecondsSinceEpoch,
        'updated_at': updatedAt?.millisecondsSinceEpoch,
      };

  factory WordProgress.fromSnapshotJson(Map<String, dynamic> json) {
    DateTime? parseMs(dynamic v) =>
        v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;

    return WordProgress(
      wordKey: json['word_key'] as String,
      status: WordLearningStatus.fromDb(json['status'] as String? ?? 'new'),
      isStarred: (json['is_starred'] as int? ?? 0) == 1,
      knownCount: json['known_count'] as int? ?? 0,
      unknownCount: json['unknown_count'] as int? ?? 0,
      consecutiveKnown: json['consecutive_known'] as int? ?? 0,
      fsrsState: json['fsrs_state'] as int? ?? 0,
      fsrsStep: json['fsrs_step'] as int?,
      stability: (json['stability'] as num?)?.toDouble(),
      difficulty: (json['difficulty'] as num?)?.toDouble(),
      elapsedDays: json['elapsed_days'] as int? ?? 0,
      scheduledDays: json['scheduled_days'] as int? ?? 0,
      reps: json['reps'] as int? ?? 0,
      lapses: json['lapses'] as int? ?? 0,
      dueAt: parseMs(json['due_at']),
      lastReviewedAt: parseMs(json['last_reviewed_at']),
      learnedAt: parseMs(json['learned_at']),
      starredAt: parseMs(json['starred_at']),
      updatedAt: parseMs(json['updated_at']),
    );
  }
}

/// Parameters for launching a Swipe Review deck.
@immutable
class ReviewDeckRequest {
  const ReviewDeckRequest({
    required this.title,
    required this.deckType,
    required this.wordKeys,
    this.listId,
    this.chineseFront = false,
  });

  final String title;
  final StudyDeckType deckType;
  final List<String> wordKeys;
  final String? listId;

  /// When true, card front shows Chinese meaning (ZH -> EN active recall)
  /// instead of the English headword.
  final bool chineseFront;
}

/// User-created custom vocabulary list (MVP).
/// References official words by stable [wordKey] without duplicating word content
/// or FSRS progress.
@immutable
class WordListModel {
  const WordListModel({
    required this.id,
    required this.name,
    required this.createdAt,
    this.wordKeys = const <String>[],
  });

  static const int maxNameLength = 20;

  final String id;
  final String name;
  final DateTime createdAt;
  final List<String> wordKeys;

  int get count => wordKeys.length;

  bool contains(String wordKey) => wordKeys.contains(wordKey);

  WordListModel copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    List<String>? wordKeys,
  }) {
    return WordListModel(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      wordKeys: wordKeys ?? this.wordKeys,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'created_at': createdAt.millisecondsSinceEpoch,
        'word_keys': wordKeys,
      };

  static WordListModel fromJson(Map<String, dynamic> json) {
    final createdMs = (json['created_at'] as num?)?.toInt() ?? 0;
    final rawKeys = json['word_keys'];
    final keys = <String>[];
    if (rawKeys is List) {
      for (final k in rawKeys) {
        if (k is String && k.isNotEmpty) {
          keys.add(k);
        }
      }
    }
    return WordListModel(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
      wordKeys: keys,
    );
  }
}
