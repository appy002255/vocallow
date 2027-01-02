import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/passage_models.dart';
import '../../data/models/vocab_models.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/archive_icon.dart';
import '../../widgets/particle_burst.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/star_icon.dart';
import 'passage_quiz_screen.dart';

enum RandomQuizMode { pastExam, levelVocab, examVault }

enum VocabQuizStyle { cloze, enToZh }

enum ExamYearRange { all10, recent5, recent3 }

enum ExamVaultFilter { all, starred, active, archived }

@immutable
class GeneratedQuizOption {
  const GeneratedQuizOption({
    required this.label,
    required this.primaryText,
    this.revealMeaning,
    this.linkedWord,
  });

  final String label;
  final String primaryText;
  final String? revealMeaning;
  final VocabWord? linkedWord;
}

@immutable
class GeneratedQuizQuestion {
  const GeneratedQuizQuestion({
    required this.badgeText,
    required this.stemText,
    required this.speakText,
    required this.options,
    required this.answerLabel,
    required this.explanationZh,
    this.primaryWordKey,
    this.examId,
  });

  final String badgeText;
  final String stemText;
  final String speakText;
  final List<GeneratedQuizOption> options;
  final String answerLabel;
  final String explanationZh;
  final String? primaryWordKey;
  final String? examId;
}

/// Looks up a [VocabWord] from [store] by exact match, variants/inflections,
/// or simple English lemmatization (`-ies/-ied/-es/-s/-ed/-ing`).
VocabWord? lookupVocabWordBySurface(VocabStoreState store, String surface) {
  final clean = surface.trim().toLowerCase();
  if (clean.isEmpty) return null;

  for (final w in store.words) {
    if (w.word.toLowerCase() == clean) return w;
  }
  for (final w in store.words) {
    if (w.variants.any((v) => v.toLowerCase() == clean) ||
        w.inflections.any((v) => v.toLowerCase() == clean) ||
        w.derivedForms.any((d) => d.word.toLowerCase() == clean)) {
      return w;
    }
  }

  final candidates = <String>{};
  if (clean.endsWith('ies') && clean.length > 4) {
    candidates.add('${clean.substring(0, clean.length - 3)}y');
  }
  if (clean.endsWith('ied') && clean.length > 4) {
    candidates.add('${clean.substring(0, clean.length - 3)}y');
  }
  if (clean.endsWith('es') && clean.length > 3) {
    candidates.add(clean.substring(0, clean.length - 2));
    candidates.add(clean.substring(0, clean.length - 1));
  } else if (clean.endsWith('s') && clean.length > 2) {
    candidates.add(clean.substring(0, clean.length - 1));
  }
  if (clean.endsWith('ed') && clean.length > 3) {
    final stem = clean.substring(0, clean.length - 2);
    candidates.add(stem);
    candidates.add(clean.substring(0, clean.length - 1));
    if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
      candidates.add(stem.substring(0, stem.length - 1));
    }
  }
  if (clean.endsWith('ing') && clean.length > 4) {
    final stem = clean.substring(0, clean.length - 3);
    candidates.add(stem);
    candidates.add('${stem}e');
    if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
      candidates.add(stem.substring(0, stem.length - 1));
    }
  }

  // Common derivational suffix fallbacks (e.g. exam option surfaces -> base word).
  void addStemForms(String stem, {bool allowY = false, bool allowDropE = false}) {
    if (stem.length < 3) return;
    candidates.add(stem);
    if (allowDropE) candidates.add('${stem}e');
    if (allowY) candidates.add('${stem}y');
  }

  if (clean.endsWith('ments') && clean.length > 7) {
    addStemForms(clean.substring(0, clean.length - 5), allowDropE: true);
  }
  if (clean.endsWith('ment') && clean.length > 6) {
    addStemForms(clean.substring(0, clean.length - 4), allowDropE: true);
  }
  if (clean.endsWith('ably') && clean.length > 6) {
    final stem = clean.substring(0, clean.length - 4);
    addStemForms(stem, allowDropE: true, allowY: true);
    candidates.add('${stem}able');
  }
  if (clean.endsWith('ibly') && clean.length > 6) {
    final stem = clean.substring(0, clean.length - 4);
    addStemForms(stem, allowDropE: true);
    candidates.add('${stem}ible');
  }
  if (clean.endsWith('able') && clean.length > 6) {
    addStemForms(clean.substring(0, clean.length - 4), allowDropE: true, allowY: true);
  }
  if (clean.endsWith('ation') && clean.length > 7) {
    addStemForms(clean.substring(0, clean.length - 5), allowDropE: true);
    candidates.add('${clean.substring(0, clean.length - 5)}ate');
  }
  if (clean.endsWith('ful') && clean.length > 5) {
    final stem = clean.substring(0, clean.length - 3);
    addStemForms(stem, allowDropE: true);
    if (stem.endsWith('i') && stem.length > 3) {
      candidates.add('${stem.substring(0, stem.length - 1)}y');
    }
  }
  if (clean.endsWith('ious') && clean.length > 6) {
    addStemForms(clean.substring(0, clean.length - 4), allowDropE: true, allowY: true);
  }
  if (clean.endsWith('al') && clean.length > 4) {
    addStemForms(clean.substring(0, clean.length - 2), allowDropE: true);
  }
  if (clean.endsWith('ily') && clean.length > 5) {
    candidates.add('${clean.substring(0, clean.length - 3)}y');
  } else if (clean.endsWith('ly') && clean.length > 4) {
    final stem = clean.substring(0, clean.length - 2);
    addStemForms(stem, allowDropE: true);
    if (stem.endsWith('b')) {
      candidates.add('${stem}le');
    }
  }
  if (clean.endsWith('er') && clean.length > 4) {
    final stem = clean.substring(0, clean.length - 2);
    addStemForms(stem, allowDropE: true);
    if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
      candidates.add(stem.substring(0, stem.length - 1));
    }
  }

  for (final cand in candidates) {
    for (final w in store.words) {
      if (w.word.toLowerCase() == cand) return w;
    }
  }
  return null;
}

GeneratedQuizQuestion buildQuestionFromExam(
  VocabStoreState store,
  ExamQuestion q,
) {
  final opts = q.options.map((opt) {
    final matched = lookupVocabWordBySurface(store, opt.word);
    return GeneratedQuizOption(
      label: opt.label,
      primaryText: opt.word,
      revealMeaning: matched?.zhMeaning,
      linkedWord: matched,
    );
  }).toList(growable: false);

  VocabWord? answerWord;
  for (final o in opts) {
    if (o.label == q.answerLabel) {
      answerWord = o.linkedWord;
      break;
    }
  }

  return GeneratedQuizQuestion(
    badgeText: '${q.examYear} 學測英文 · 第 ${q.questionNo} 題',
    stemText: q.stemEn,
    speakText: q.stemEn.replaceAll('______', 'blank'),
    options: opts,
    answerLabel: q.answerLabel,
    explanationZh: q.explanationZh,
    primaryWordKey: answerWord?.wordKey,
    examId: q.examId,
  );
}

/// Generates deduplicated official GSAT past-exam questions from [store].
List<GeneratedQuizQuestion> generatePastExamQuiz({
  required VocabStoreState store,
  required ExamYearRange yearRange,
  required int count,
  bool starredOnly = false,
  bool excludeArchived = true,
  int? seed,
}) {
  final minYear = switch (yearRange) {
    ExamYearRange.all10 => 106,
    ExamYearRange.recent5 => 111,
    ExamYearRange.recent3 => 113,
  };

  final pool = store.allUniqueExamQuestions.where((q) {
    if (q.examYear < minYear) return false;
    final p = store.examProgressFor(q.examId);
    if (starredOnly && !p.isStarred) return false;
    if (excludeArchived && p.isArchived) return false;
    return true;
  }).toList();

  pool.shuffle(math.Random(seed));

  return pool
      .take(count)
      .map((q) => buildQuestionFromExam(store, q))
      .toList(growable: false);
}

/// Generates random multiple-choice vocabulary questions for selected [levels].
List<GeneratedQuizQuestion> generateLevelVocabQuiz({
  required VocabStoreState store,
  required Set<int> levels,
  required VocabQuizStyle style,
  required int count,
  int? seed,
}) {
  final rng = math.Random(seed);
  final pool = store.coreGsatWords
      .where((w) => levels.contains(w.gsatLevel) && w.zhMeaning.isNotEmpty)
      .toList();
  if (pool.length < 4) return const <GeneratedQuizQuestion>[];

  final candidates = style == VocabQuizStyle.cloze
      ? pool
          .where(
            (w) =>
                w.exampleEn != null &&
                w.exampleEn!.isNotEmpty &&
                w.highlightTargets.isNotEmpty,
          )
          .toList()
      : List<VocabWord>.from(pool);

  final effectiveCandidates = candidates.length >= 4 ? candidates : pool;
  effectiveCandidates.shuffle(rng);

  const labels = <String>['A', 'B', 'C', 'D'];
  final out = <GeneratedQuizQuestion>[];

  for (final target in effectiveCandidates) {
    if (out.length >= count) break;

    String stem;
    String speakText;
    if (style == VocabQuizStyle.cloze &&
        target.exampleEn != null &&
        target.exampleEn!.isNotEmpty) {
      final pattern = target.highlightTargets.map(RegExp.escape).join('|');
      final regex = RegExp(
        '(?<![A-Za-z])($pattern)(?![A-Za-z])',
        caseSensitive: false,
      );
      if (!regex.hasMatch(target.exampleEn!)) {
        if (candidates.length > count) continue;
        stem = target.rawHeadword;
        speakText = target.effectiveTtsText;
      } else {
        stem = target.exampleEn!.replaceFirst(regex, '______');
        speakText = target.exampleEn!;
      }
    } else {
      stem = target.rawHeadword;
      speakText = target.effectiveTtsText;
    }

    final sameLevelPos = pool
        .where(
          (w) =>
              w.wordKey != target.wordKey &&
              w.gsatLevel == target.gsatLevel &&
              w.pos == target.pos,
        )
        .toList();
    final sameLevel = pool
        .where(
          (w) =>
              w.wordKey != target.wordKey && w.gsatLevel == target.gsatLevel,
        )
        .toList();

    final distractors = <VocabWord>[];
    final seenKeys = <String>{target.wordKey};

    void pickFrom(List<VocabWord> source) {
      if (distractors.length >= 3 || source.isEmpty) return;
      final copy = List<VocabWord>.from(source)..shuffle(rng);
      for (final w in copy) {
        if (distractors.length >= 3) break;
        if (seenKeys.add(w.wordKey)) {
          distractors.add(w);
        }
      }
    }

    pickFrom(sameLevelPos);
    pickFrom(sameLevel);
    pickFrom(pool);
    if (distractors.length < 3) continue;

    final allFour = <VocabWord>[target, ...distractors]..shuffle(rng);
    var answerLabel = 'A';
    final opts = <GeneratedQuizOption>[];
    for (var i = 0; i < 4; i++) {
      final w = allFour[i];
      if (w.wordKey == target.wordKey) {
        answerLabel = labels[i];
      }
      if (style == VocabQuizStyle.enToZh) {
        opts.add(
          GeneratedQuizOption(
            label: labels[i],
            primaryText: w.zhMeaning,
            revealMeaning: '${w.word}  (${w.pos})',
            linkedWord: w,
          ),
        );
      } else {
        opts.add(
          GeneratedQuizOption(
            label: labels[i],
            primaryText: w.word,
            revealMeaning: w.zhMeaning,
            linkedWord: w,
          ),
        );
      }
    }

    final expParts = <String>[
      '${target.word}（${target.pos}）${target.zhMeaning}',
      if (target.exampleZh != null && target.exampleZh!.isNotEmpty)
        target.exampleZh!,
    ];

    out.add(
      GeneratedQuizQuestion(
        badgeText:
            'Lv.${target.gsatLevel} · ${style == VocabQuizStyle.cloze ? '例句克漏字' : '英文選繁中'}',
        stemText: stem,
        speakText: speakText,
        options: opts,
        answerLabel: answerLabel,
        explanationZh: expParts.join('\n'),
        primaryWordKey: target.wordKey,
      ),
    );
  }

  return out;
}

class RandomQuizScreen extends ConsumerStatefulWidget {
  const RandomQuizScreen({super.key});

  @override
  ConsumerState<RandomQuizScreen> createState() => _RandomQuizScreenState();
}

class _RandomQuizScreenState extends ConsumerState<RandomQuizScreen> {
  RandomQuizMode _mode = RandomQuizMode.pastExam;
  ExamYearRange _yearRange = ExamYearRange.all10;
  bool _pastExamStarredOnly = false;
  bool _pastExamExcludeArchived = true;
  VocabQuizStyle _vocabStyle = VocabQuizStyle.cloze;
  late Set<int> _selectedLevels;
  int _questionCount = 10;

  // Exam Vault search & filter state
  final TextEditingController _vaultSearchController = TextEditingController();
  final ValueNotifier<bool> _vaultControlsVisible = ValueNotifier<bool>(true);
  late final PageController _modePageController =
      PageController(initialPage: _mode.index);
  String _vaultQuery = '';
  ExamVaultFilter _vaultFilter = ExamVaultFilter.all;
  int? _vaultYear;

  bool _handleVaultScroll(ScrollUpdateNotification notification) {
    final delta = notification.scrollDelta ?? 0;
    final pixels = notification.metrics.pixels;
    if (pixels <= 8 && !_vaultControlsVisible.value) {
      _vaultControlsVisible.value = true;
    } else if (delta > 6 && pixels > 48 && _vaultControlsVisible.value) {
      _vaultControlsVisible.value = false;
    } else if (delta < -6 && !_vaultControlsVisible.value) {
      _vaultControlsVisible.value = true;
    }
    return false;
  }

  List<GeneratedQuizQuestion>? _questions;
  int _currentIndex = 0;
  String? _pickedLabel;
  int _correctCount = 0;
  final Set<String> _wrongWordKeys = <String>{};

  @override
  void initState() {
    super.initState();
    _selectedLevels = Set<int>.from(
      ref.read(appSettingsProvider).dailyMixLevels,
    );
  }

  @override
  void dispose() {
    _modePageController.dispose();
    _vaultControlsVisible.dispose();
    _vaultSearchController.dispose();
    super.dispose();
  }

  void _toggleLevel(int lvl) {
    setState(() {
      if (_selectedLevels.contains(lvl)) {
        if (_selectedLevels.length <= 1) return;
        _selectedLevels.remove(lvl);
      } else {
        _selectedLevels.add(lvl);
      }
    });
  }

  void _startQuizWithList(List<GeneratedQuizQuestion> generated) {
    if (generated.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('目前篩選範圍內沒有足夠題目，請放寬條件再試')),
      );
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _questions = generated;
      _currentIndex = 0;
      _pickedLabel = null;
      _correctCount = 0;
      _wrongWordKeys.clear();
    });
  }

  void _startQuiz() {
    final store = ref.read(vocabStoreProvider);
    final generated = _mode == RandomQuizMode.pastExam
        ? generatePastExamQuiz(
            store: store,
            yearRange: _yearRange,
            count: _questionCount,
            starredOnly: _pastExamStarredOnly,
            excludeArchived: _pastExamExcludeArchived,
          )
        : generateLevelVocabQuiz(
            store: store,
            levels: _selectedLevels,
            style: _vocabStyle,
            count: _questionCount,
          );
    _startQuizWithList(generated);
  }

  void _pickAnswer(GeneratedQuizQuestion q, String label) {
    if (_pickedLabel != null) return;
    HapticFeedback.selectionClick();
    final isRight = label == q.answerLabel;
    if (q.examId != null) {
      ref
          .read(vocabStoreProvider.notifier)
          .recordExamAnswer(q.examId!, isCorrect: isRight);
    }
    setState(() {
      _pickedLabel = label;
      if (isRight) {
        _correctCount++;
      } else if (q.primaryWordKey != null) {
        _wrongWordKeys.add(q.primaryWordKey!);
      }
    });
  }

  void _nextQuestion() {
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex++;
      _pickedLabel = null;
    });
  }

  void _jumpToWord(VocabWord word) {
    context.push('/word/${Uri.encodeComponent(word.wordKey)}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final questions = _questions;
    final isFinished =
        questions != null && _currentIndex >= questions.length;

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        child: questions == null
            ? _buildSetupOrVaultView(context)
            : isFinished
                ? _buildResultView(context, questions.length)
                : _buildActiveQuestionView(
                    context,
                    questions[_currentIndex],
                    questions.length,
                  ),
      ),
    );
  }

  Widget _buildSetupOrVaultView(BuildContext context) {
    final theme = context.marshmallow;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  if (context.canPop()) ...<Widget>[
                    SquishyTap(
                      pressedScale: 0.90,
                      onTap: () => context.pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.arrowLeft,
                          size: 18,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    '考題測驗與題庫',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              MarshmallowSlidingSegmented<RandomQuizMode>(
                height: 44,
                selectedValue: _mode,
                pageController: _modePageController,
                items: const <({
                  RandomQuizMode value,
                  String label,
                  IconData? icon
                })>[
                  (
                    value: RandomQuizMode.pastExam,
                    label: '歷屆真題',
                    icon: LucideIcons.fileCheck2,
                  ),
                  (
                    value: RandomQuizMode.levelVocab,
                    label: '級數單字',
                    icon: LucideIcons.layers,
                  ),
                  (
                    value: RandomQuizMode.examVault,
                    label: '題庫歸檔',
                    icon: LucideIcons.archive,
                  ),
                ],
                onSelected: (m) {
                  setState(() => _mode = m);
                  if (_modePageController.hasClients) {
                    _modePageController.animateToPage(
                      m.index,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                    );
                  }
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView(
            controller: _modePageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (index) {
              final next = RandomQuizMode.values[index];
              if (_mode != next) {
                setState(() => _mode = next);
              }
            },
            children: <Widget>[
              _buildQuizSetupBody(context, RandomQuizMode.pastExam),
              _buildQuizSetupBody(context, RandomQuizMode.levelVocab),
              _buildExamVaultBody(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuizSetupBody(
    BuildContext context,
    RandomQuizMode displayMode,
  ) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (displayMode == RandomQuizMode.pastExam) ...<Widget>[
                Text(
                  '歷屆年份範圍',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _buildChoicePill(
                      context,
                      label: '全部 10 年（106–115）',
                      selected: _yearRange == ExamYearRange.all10,
                      onTap: () =>
                          setState(() => _yearRange = ExamYearRange.all10),
                    ),
                    _buildChoicePill(
                      context,
                      label: '近 5 年（111–115）',
                      selected: _yearRange == ExamYearRange.recent5,
                      onTap: () =>
                          setState(() => _yearRange = ExamYearRange.recent5),
                    ),
                    _buildChoicePill(
                      context,
                      label: '近 3 年（113–115）',
                      selected: _yearRange == ExamYearRange.recent3,
                      onTap: () =>
                          setState(() => _yearRange = ExamYearRange.recent3),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _buildChoicePill(
                      context,
                      label: '排除已歸檔（${store.totalArchivedExamCount}）',
                      selected: _pastExamExcludeArchived,
                      onTap: () => setState(
                        () => _pastExamExcludeArchived =
                            !_pastExamExcludeArchived,
                      ),
                    ),
                    _buildChoicePill(
                      context,
                      label: '只刷收藏題（${store.totalStarredExamCount}）',
                      selected: _pastExamStarredOnly,
                      onTap: () => setState(
                        () => _pastExamStarredOnly = !_pastExamStarredOnly,
                      ),
                    ),
                  ],
                ),
              ] else ...<Widget>[
                Text(
                  '選擇出題級數',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List<Widget>.generate(6, (idx) {
                    final lvl = idx + 1;
                    final selected = _selectedLevels.contains(lvl);
                    final palette = theme.levelPalette(lvl);
                    return SquishyTap(
                      pressedScale: 0.92,
                      onTap: () => _toggleLevel(lvl),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? palette.bg
                              : theme.bgSurfaceSecondary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Text(
                          'Lv.$lvl',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? palette.text
                                : theme.textTertiary,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 18),
                Text(
                  '測驗題型',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                MarshmallowSlidingSegmented<VocabQuizStyle>(
                  height: 40,
                  selectedValue: _vocabStyle,
                  items: const <({
                    VocabQuizStyle value,
                    String label,
                    IconData? icon
                  })>[
                    (
                      value: VocabQuizStyle.cloze,
                      label: '例句克漏字',
                      icon: null,
                    ),
                    (
                      value: VocabQuizStyle.enToZh,
                      label: '英文選繁中',
                      icon: null,
                    ),
                  ],
                  onSelected: (s) => setState(() => _vocabStyle = s),
                ),
              ],
              const SizedBox(height: 18),
              Divider(color: theme.borderSubtle),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    '題目數量',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.brandSoftBg,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      '$_questionCount 題',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: theme.brandSoftText,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _questionCount.toDouble().clamp(5, 30),
                min: 5,
                max: 30,
                divisions: 5,
                onChanged: (v) => setState(() => _questionCount = v.round()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: SquishyTap(
            pressedScale: 0.97,
            onTap: _startQuiz,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: theme.brandSoftBg,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              alignment: Alignment.center,
              child: Text(
                '開始隨機測驗',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: theme.brandSoftText,
                ),
              ),
            ),
          ),
        ),
        if (displayMode == RandomQuizMode.pastExam)
          ref.watch(examPassagesProvider).when(
                data: (allPassages) {
                  final minYear = switch (_yearRange) {
                    ExamYearRange.all10 => 106,
                    ExamYearRange.recent5 => 111,
                    ExamYearRange.recent3 => 113,
                  };
                  final cloze = allPassages
                      .where(
                        (p) =>
                            p.section == PassageSectionType.cloze &&
                            p.examYear >= minYear,
                      )
                      .toList(growable: false);
                  final fill = allPassages
                      .where(
                        (p) =>
                            p.section == PassageSectionType.fillBlank &&
                            p.examYear >= minYear,
                      )
                      .toList(growable: false);
                  if (cloze.isEmpty && fill.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '文章題組',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: SquishyTap(
                                onTap: cloze.isEmpty
                                    ? null
                                    : () => Navigator.of(
                                          context,
                                          rootNavigator: true,
                                        ).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => PassageQuizScreen(
                                              passages: cloze,
                                            ),
                                          ),
                                        ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 15,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.bgSurface,
                                    borderRadius: BorderRadius.circular(
                                      MarshmallowRadii.card,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '綜合測驗',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: theme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${cloze.length} 篇',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: theme.brandSoftText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SquishyTap(
                                onTap: fill.isEmpty
                                    ? null
                                    : () => Navigator.of(
                                          context,
                                          rootNavigator: true,
                                        ).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => PassageQuizScreen(
                                              passages: fill,
                                            ),
                                          ),
                                        ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 15,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.bgSurface,
                                    borderRadius: BorderRadius.circular(
                                      MarshmallowRadii.card,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '文意選填',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: theme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${fill.length} 篇',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: theme.brandSoftText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
      ],
    );
  }

  Widget _buildExamVaultBody(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final notifier = ref.read(vocabStoreProvider.notifier);

    final allExams = store.allUniqueExamQuestions;
    final years = allExams.map((e) => e.examYear).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    final query = _vaultQuery.trim().toLowerCase();
    final filtered = allExams.where((q) {
      if (_vaultYear != null && q.examYear != _vaultYear) return false;
      final p = store.examProgressFor(q.examId);
      switch (_vaultFilter) {
        case ExamVaultFilter.all:
          break;
        case ExamVaultFilter.starred:
          if (!p.isStarred) return false;
        case ExamVaultFilter.active:
          if (p.isArchived) return false;
        case ExamVaultFilter.archived:
          if (!p.isArchived) return false;
      }
      if (query.isEmpty) return true;
      if (q.stemEn.toLowerCase().contains(query)) return true;
      if (q.examYear.toString().contains(query)) return true;
      return q.options.any((o) => o.word.toLowerCase().contains(query));
    }).toList();

    return Stack(
      children: <Widget>[
        NotificationListener<ScrollUpdateNotification>(
          onNotification: _handleVaultScroll,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Search bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: TextField(
                        controller: _vaultSearchController,
                        onChanged: (v) => setState(() => _vaultQuery = v),
                        decoration: InputDecoration(
                          hintText: '搜尋題目、單字或年份',
                          prefixIcon: Icon(
                            LucideIcons.search,
                            size: 17,
                            color: theme.textTertiary,
                          ),
                          suffixIcon: _vaultQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(LucideIcons.x, size: 16),
                                  onPressed: () {
                                    _vaultSearchController.clear();
                                    setState(() => _vaultQuery = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: theme.bgSurface,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.pill),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),

                    // Status filter pills (borderless)
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: <Widget>[
                          _buildVaultFilterPill(
                            context,
                            label: '全部 (${allExams.length})',
                            selected: _vaultFilter == ExamVaultFilter.all,
                            onTap: () => setState(
                              () => _vaultFilter = ExamVaultFilter.all,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildVaultFilterPill(
                            context,
                            label: '收藏 (${store.totalStarredExamCount})',
                            iconWidget: MarshmallowStarIcon(
                              filled: true,
                              size: 14,
                              color: _vaultFilter == ExamVaultFilter.starred
                                  ? theme.brandSoftText
                                  : theme.star.accent,
                            ),
                            selected: _vaultFilter == ExamVaultFilter.starred,
                            onTap: () => setState(
                              () => _vaultFilter = ExamVaultFilter.starred,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildVaultFilterPill(
                            context,
                            label: '未歸檔',
                            selected: _vaultFilter == ExamVaultFilter.active,
                            onTap: () => setState(
                              () => _vaultFilter = ExamVaultFilter.active,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildVaultFilterPill(
                            context,
                            label: '已歸檔 (${store.totalArchivedExamCount})',
                            selected: _vaultFilter == ExamVaultFilter.archived,
                            onTap: () => setState(
                              () => _vaultFilter = ExamVaultFilter.archived,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Year filter pills (wrap cleanly with zero clipping)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          _buildChoicePill(
                            context,
                            label: '全部年份',
                            selected: _vaultYear == null,
                            compact: true,
                            onTap: () => setState(() => _vaultYear = null),
                          ),
                          for (final y in years)
                            _buildChoicePill(
                              context,
                              label: '$y 年',
                              selected: _vaultYear == y,
                              compact: true,
                              onTap: () => setState(
                                () => _vaultYear = (_vaultYear == y) ? null : y,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      '沒有符合條件的歷屆題目',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.textTertiary,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 156),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final q = filtered[idx];
                      final p = store.examProgressFor(q.examId);
                      return SquishyTap(
                        pressedScale: 0.98,
                        onTap: () => _startQuizWithList(
                          <GeneratedQuizQuestion>[
                            buildQuestionFromExam(store, q),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.bgSurface,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.item),
                            boxShadow: theme.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.brandSoftBg,
                                      borderRadius: BorderRadius.circular(
                                        MarshmallowRadii.pill,
                                      ),
                                    ),
                                    child: Text(
                                      '${q.examYear} 學測 · 第 ${q.questionNo} 題',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: theme.brandSoftText,
                                      ),
                                    ),
                                  ),
                                  if (p.isArchived) ...<Widget>[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.known.bg,
                                        borderRadius: BorderRadius.circular(
                                          MarshmallowRadii.pill,
                                        ),
                                      ),
                                      child: Text(
                                        '已歸檔',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: theme.known.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  SquishyTap(
                                    pressedScale: 0.85,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      notifier.toggleExamStar(q.examId);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: MarshmallowStarIcon(
                                        filled: p.isStarred,
                                        size: 19,
                                        color: p.isStarred
                                            ? theme.star.accent
                                            : theme.textTertiary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  SquishyTap(
                                    pressedScale: 0.85,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      notifier.toggleExamArchive(q.examId);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: MarshmallowArchiveIcon(
                                        archived: p.isArchived,
                                        size: 17,
                                        color: p.isArchived
                                            ? theme.known.text
                                            : theme.textTertiary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                q.stemEn,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textPrimary,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: q.options
                                    .map(
                                      (o) => Text(
                                        '(${o.label}) ${o.word}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: theme.textTertiary,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        if (filtered.isNotEmpty)
          Positioned(
            left: 20,
            right: 20,
            bottom: 88,
            child: ValueListenableBuilder<bool>(
              valueListenable: _vaultControlsVisible,
              builder: (context, visible, child) {
                return IgnorePointer(
                  ignoring: !visible,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    offset: visible ? Offset.zero : const Offset(0, 1.8),
                    child: child,
                  ),
                );
              },
              child: SquishyTap(
                onTap: () {
                  final list = filtered
                      .map((q) => buildQuestionFromExam(store, q))
                      .toList();
                  _startQuizWithList(list);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: theme.brandSoftBg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '開始測驗（${filtered.length} 題）',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: theme.brandSoftText,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActiveQuestionView(
    BuildContext context,
    GeneratedQuizQuestion q,
    int total,
  ) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final notifier = ref.read(vocabStoreProvider.notifier);
    final tts = ref.read(pronunciationServiceProvider);
    final answered = _pickedLabel != null;
    final isCorrect = _pickedLabel == q.answerLabel;
    final examProgress =
        q.examId != null ? store.examProgressFor(q.examId!) : null;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          child: Row(
            children: <Widget>[
              SquishyTap(
                pressedScale: 0.90,
                onTap: () => setState(() => _questions = null),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.bgSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.x,
                    size: 18,
                    color: theme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          q.examId != null ? '歷屆學測真題' : '指定級數測驗',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                        Text(
                          '${_currentIndex + 1} / $total',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                      child: LinearProgressIndicator(
                        value: ((_currentIndex + (answered ? 1 : 0)) / total)
                            .clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: theme.bgSurfaceSecondary,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          theme.brandPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.bgSurface,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                    boxShadow: theme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.brandSoftBg,
                              borderRadius:
                                  BorderRadius.circular(MarshmallowRadii.pill),
                            ),
                            child: Text(
                              q.badgeText,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: theme.brandSoftText,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (q.examId != null &&
                              examProgress != null) ...<Widget>[
                            SquishyTap(
                              pressedScale: 0.88,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.toggleExamStar(q.examId!);
                              },
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: theme.bgSurfaceSecondary,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: MarshmallowStarIcon(
                                  filled: examProgress.isStarred,
                                  size: 17,
                                  color: examProgress.isStarred
                                      ? theme.star.accent
                                      : theme.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SquishyTap(
                              pressedScale: 0.88,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.toggleExamArchive(q.examId!);
                              },
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: examProgress.isArchived
                                      ? theme.known.bg
                                      : theme.bgSurfaceSecondary,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: MarshmallowArchiveIcon(
                                  archived: examProgress.isArchived,
                                  size: 15,
                                  color: examProgress.isArchived
                                      ? theme.known.text
                                      : theme.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          SquishyTap(
                            pressedScale: 0.90,
                            onTap: () => tts.speakText(q.speakText),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: theme.bgSurfaceSecondary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                LucideIcons.volume2,
                                size: 16,
                                color: theme.brandSoftText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        q.stemText,
                        style: TextStyle(
                          fontSize: _mode == RandomQuizMode.levelVocab &&
                                  _vocabStyle == VocabQuizStyle.enToZh
                              ? 26
                              : 16,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Options (borderless Marshmallow)
                ...q.options.map((opt) {
                  final isPicked = _pickedLabel == opt.label;
                  final isRightOpt = opt.label == q.answerLabel;
                  Color bg = theme.bgSurface;
                  Color textCol = theme.textPrimary;
                  IconData? trailingIcon;

                  if (answered) {
                    if (isRightOpt) {
                      bg = theme.known.bg;
                      textCol = theme.known.text;
                      trailingIcon = LucideIcons.circleCheck;
                    } else if (isPicked && !isRightOpt) {
                      bg = theme.unknown.bg;
                      textCol = theme.unknown.text;
                      trailingIcon = LucideIcons.circleX;
                    }
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SquishyTap(
                      pressedScale: 0.98,
                      onTap: () {
                        if (!answered) {
                          _pickAnswer(q, opt.label);
                        } else if (opt.linkedWord != null) {
                          _jumpToWord(opt.linkedWord!);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.item),
                        ),
                        child: Row(
                          children: <Widget>[
                            Text(
                              '(${opt.label})',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: textCol,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    opt.primaryText,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: textCol,
                                    ),
                                  ),
                                  if (answered &&
                                      opt.revealMeaning != null &&
                                      opt.revealMeaning!.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 2),
                                    Text(
                                      opt.revealMeaning!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: (isRightOpt || isPicked)
                                            ? textCol.withValues(alpha: 0.85)
                                            : theme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (trailingIcon != null) ...<Widget>[
                              const SizedBox(width: 6),
                              Icon(trailingIcon, size: 17, color: textCol),
                            ],
                            if (answered && opt.linkedWord != null) ...<Widget>[
                              const SizedBox(width: 6),
                              Icon(
                                LucideIcons.arrowUpRight,
                                size: 16,
                                color: (isRightOpt || isPicked)
                                    ? textCol.withValues(alpha: 0.85)
                                    : theme.brandSoftText,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                if (answered) ...<Widget>[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isCorrect ? theme.known.bg : theme.star.bg,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.item),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          isCorrect
                              ? '答對了！正解：(${q.answerLabel})'
                              : '正解：(${q.answerLabel})',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color:
                                isCorrect ? theme.known.text : theme.star.text,
                          ),
                        ),
                        if (q.explanationZh.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            q.explanationZh,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: SquishyTap(
                      onTap: _nextQuestion,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: theme.brandPrimary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                          boxShadow: theme.ctaGlowShadow,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _currentIndex + 1 >= total ? '查看結算成績' : '下一題',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: theme.brandOnPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultView(BuildContext context, int total) {
    final theme = context.marshmallow;
    final accuracy = total == 0 ? 100 : ((_correctCount / total) * 100).round();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
            boxShadow: theme.flashcardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MarshmallowBurst(
                trigger: accuracy >= 80,
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: theme.known.bg,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    LucideIcons.award,
                    size: 32,
                    color: theme.known.text,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '測驗完成：$accuracy%',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '共 $total 題・答對 $_correctCount 題・錯題 ${total - _correctCount} 題',
                style: TextStyle(
                  fontSize: 14,
                  color: theme.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              if (_wrongWordKeys.isNotEmpty) ...<Widget>[
                SizedBox(
                  width: double.infinity,
                  child: SquishyTap(
                    onTap: () {
                      context.push(
                        '/review',
                        extra: ReviewDeckRequest(
                          title: '測驗錯題複習',
                          deckType: StudyDeckType.customFilter,
                          wordKeys: _wrongWordKeys.toList(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: theme.unknown.bg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '把錯題 ${_wrongWordKeys.length} 字轉成字卡複習',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: theme.unknown.text,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: SquishyTap(
                  onTap: () => setState(() => _questions = null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: theme.brandPrimary,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                      boxShadow: theme.ctaGlowShadow,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '返回題庫與設定',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.brandOnPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SquishyTap(
                onTap: () => context.pop(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '返回首頁',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVaultFilterPill(
    BuildContext context, {
    required String label,
    Widget? iconWidget,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = context.marshmallow;
    return SquishyTap(
      pressedScale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? theme.brandSoftBg : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (iconWidget != null) ...<Widget>[
              iconWidget,
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? theme.brandSoftText : theme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChoicePill(
    BuildContext context, {
    required String label,
    required bool selected,
    bool compact = false,
    required VoidCallback onTap,
  }) {
    final theme = context.marshmallow;
    return SquishyTap(
      pressedScale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 11 : 13,
          vertical: compact ? 5 : 8,
        ),
        decoration: BoxDecoration(
          color: selected ? theme.brandSoftBg : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: compact ? 12 : 13,
            fontWeight: FontWeight.w800,
            color: selected ? theme.brandSoftText : theme.textSecondary,
          ),
        ),
      ),
    );
  }
}
