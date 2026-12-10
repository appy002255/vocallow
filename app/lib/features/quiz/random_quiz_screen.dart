import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/vocab_models.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/squishy_tap.dart';

enum RandomQuizMode { pastExam, levelVocab }

enum VocabQuizStyle { cloze, enToZh }

enum ExamYearRange { all10, recent5, recent3 }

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
  });

  final String badgeText;
  final String stemText;
  final String speakText;
  final List<GeneratedQuizOption> options;
  final String answerLabel;
  final String explanationZh;
  final String? primaryWordKey;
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

  for (final cand in candidates) {
    for (final w in store.words) {
      if (w.word.toLowerCase() == cand) return w;
    }
  }
  return null;
}

/// Generates deduplicated official GSAT past-exam questions from [store].
List<GeneratedQuizQuestion> generatePastExamQuiz({
  required VocabStoreState store,
  required ExamYearRange yearRange,
  required int count,
  int? seed,
}) {
  final minYear = switch (yearRange) {
    ExamYearRange.all10 => 106,
    ExamYearRange.recent5 => 111,
    ExamYearRange.recent3 => 113,
  };

  final uniqueById = <String, ExamQuestion>{};
  for (final w in store.words) {
    for (final q in w.examQuestions) {
      if (q.examYear < minYear || q.options.length < 4) continue;
      final id = '${q.examYear}_${q.section}_${q.questionNo}';
      uniqueById.putIfAbsent(id, () => q);
    }
  }

  final pool = uniqueById.values.toList();
  pool.shuffle(math.Random(seed));

  return pool.take(count).map((q) {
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
    );
  }).toList(growable: false);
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
          .where((w) =>
              w.exampleEn != null &&
              w.exampleEn!.isNotEmpty &&
              w.highlightTargets.isNotEmpty)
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

    // Pick 3 distractors preferring same level & same POS
    final sameLevelPos = pool
        .where((w) =>
            w.wordKey != target.wordKey &&
            w.gsatLevel == target.gsatLevel &&
            w.pos == target.pos)
        .toList();
    final sameLevel = pool
        .where((w) =>
            w.wordKey != target.wordKey && w.gsatLevel == target.gsatLevel)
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
  VocabQuizStyle _vocabStyle = VocabQuizStyle.cloze;
  late Set<int> _selectedLevels;
  int _questionCount = 10;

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

  void _startQuiz() {
    final store = ref.read(vocabStoreProvider);
    final generated = _mode == RandomQuizMode.pastExam
        ? generatePastExamQuiz(
            store: store,
            yearRange: _yearRange,
            count: _questionCount,
          )
        : generateLevelVocabQuiz(
            store: store,
            levels: _selectedLevels,
            style: _vocabStyle,
            count: _questionCount,
          );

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

  void _pickAnswer(GeneratedQuizQuestion q, String label) {
    if (_pickedLabel != null) return;
    HapticFeedback.selectionClick();
    final isRight = label == q.answerLabel;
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
      backgroundColor: theme.bgCanvas,
      body: SafeArea(
        child: questions == null
            ? _buildSetupView(context)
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

  Widget _buildSetupView(BuildContext context) {
    final theme = context.marshmallow;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      children: <Widget>[
        Row(
          children: <Widget>[
            SquishyTap(
              pressedScale: 0.90,
              onTap: () => context.pop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.bgSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.borderSubtle),
                ),
                child: Icon(
                  LucideIcons.arrowLeft,
                  size: 18,
                  color: theme.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '隨機考題測驗',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Mode Switcher
        MarshmallowSlidingSegmented<RandomQuizMode>(
          height: 44,
          selectedValue: _mode,
          items: const <({RandomQuizMode value, String label, IconData? icon})>[
            (
              value: RandomQuizMode.pastExam,
              label: '歷屆學測真題',
              icon: LucideIcons.fileCheck2,
            ),
            (
              value: RandomQuizMode.levelVocab,
              label: '指定級數單字',
              icon: LucideIcons.layers,
            ),
          ],
          onSelected: (m) => setState(() {
            _mode = m;
            if (m == RandomQuizMode.levelVocab && _questionCount == 5) {
              _questionCount = 10;
            }
          }),
        ),
        const SizedBox(height: 18),

        // Mode Config Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.card),
            border: Border.all(color: theme.borderSubtle),
            boxShadow: theme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (_mode == RandomQuizMode.pastExam) ...<Widget>[
                Text(
                  '歷屆年份範圍',
                  style: TextStyle(
                    fontSize: 14,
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
              ] else ...<Widget>[
                Text(
                  '選擇出題級數（可多選）',
                  style: TextStyle(
                    fontSize: 14,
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
                          border: Border.all(
                            color: selected
                                ? palette.text.withValues(alpha: 0.45)
                                : theme.borderSubtle,
                          ),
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
                    fontSize: 14,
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
              Text(
                '題目數量',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: (_mode == RandomQuizMode.pastExam
                        ? const <int>[5, 10, 20]
                        : const <int>[10, 20])
                    .map(
                      (cnt) => _buildChoicePill(
                        context,
                        label: '$cnt 題',
                        selected: _questionCount == cnt,
                        onTap: () => setState(() => _questionCount = cnt),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        SizedBox(
          width: double.infinity,
          child: SquishyTap(
            onTap: _startQuiz,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                color: theme.brandPrimary,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                boxShadow: theme.ctaGlowShadow,
              ),
              alignment: Alignment.center,
              child: Text(
                '開始隨機測驗',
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
    );
  }

  Widget _buildActiveQuestionView(
    BuildContext context,
    GeneratedQuizQuestion q,
    int total,
  ) {
    final theme = context.marshmallow;
    final tts = ref.read(pronunciationServiceProvider);
    final answered = _pickedLabel != null;
    final isCorrect = _pickedLabel == q.answerLabel;

    return Column(
      children: <Widget>[
        // Top Progress Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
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
                    border: Border.all(color: theme.borderSubtle),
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
                          _mode == RandomQuizMode.pastExam
                              ? '歷屆學測真題'
                              : '指定級數測驗',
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Question Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.bgSurface,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                    border: Border.all(color: theme.borderSubtle),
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
                          fontSize:
                              _mode == RandomQuizMode.levelVocab &&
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

                // Options
                ...q.options.map((opt) {
                  final isPicked = _pickedLabel == opt.label;
                  final isRightOpt = opt.label == q.answerLabel;
                  Color bg = theme.bgSurface;
                  Color border = theme.borderSubtle;
                  Color textCol = theme.textPrimary;
                  IconData? trailingIcon;

                  if (answered) {
                    if (isRightOpt) {
                      bg = theme.known.bg;
                      border = theme.known.accent;
                      textCol = theme.known.text;
                      trailingIcon = LucideIcons.circleCheck;
                    } else if (isPicked && !isRightOpt) {
                      bg = theme.unknown.bg;
                      border = theme.unknown.accent;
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
                          border: Border.all(color: border, width: 1.3),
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
                  Text(
                    '點任一選項可直接前往該單字卡介紹',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 10),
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
                              : '再看一下喔！正解：(${q.answerLabel})',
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
            border: Border.all(color: theme.borderSubtle),
            boxShadow: theme.flashcardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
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
                      '再測一輪',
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

  Widget _buildChoicePill(
    BuildContext context, {
    required String label,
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
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? theme.brandSoftBg : theme.bgSurfaceSecondary,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
          border: Border.all(
            color: selected
                ? theme.brandPrimary.withValues(alpha: 0.5)
                : theme.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? theme.brandSoftText : theme.textSecondary,
          ),
        ),
      ),
    );
  }
}
