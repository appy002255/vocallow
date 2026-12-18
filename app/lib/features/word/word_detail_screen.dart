import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/vocab_models.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../utils/syllable_splitter.dart';
import '../../utils/word_decomposition.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/star_icon.dart';
import '../quiz/random_quiz_screen.dart';

/// Dedicated Lookup Mode screen (`/word/:key`) focused on deep word exploration,
/// recursive "字 / 首 / 根 / 尾" onion-peeling decomposition, tree diagram,
/// personal morpheme anchors ("記憶救星"), GSAT past exams, and family words.
class WordDetailScreen extends ConsumerStatefulWidget {
  const WordDetailScreen({
    super.key,
    required this.wordKey,
    this.breadcrumbs = const <String>[],
  });

  final String wordKey;
  final List<String> breadcrumbs;

  @override
  ConsumerState<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends ConsumerState<WordDetailScreen> {
  bool _showEnglishDef = false;
  bool _showExampleZh = true;
  int _examIdx = 0;
  String? _pickedExamLabel;

  @override
  void initState() {
    super.initState();
    _showEnglishDef = ref.read(appSettingsProvider).englishDefinitionFirst;
  }

  void _openDecompPiece(VocabWord currentWord, WordDecompPiece piece) {
    if (piece.linkedWord != null) {
      final nextCrumbs = <String>[
        ...widget.breadcrumbs,
        currentWord.word,
      ];
      context.push(
        '/word/${Uri.encodeComponent(piece.linkedWord!.wordKey)}',
        extra: nextCrumbs,
      );
    } else if (piece.morphemeKey != null) {
      context.push(
        '/morpheme/${Uri.encodeComponent(piece.morphemeKey!)}',
      );
    }
  }

  ({Color bg, Color text, Color accent}) _roleColors(
    MarshmallowTheme theme,
    DecompRole role,
  ) {
    switch (role) {
      case DecompRole.baseWord:
        return (
          bg: theme.isDark
              ? const Color(0xFF28323B)
              : const Color(0xFFE7EEF4),
          text: theme.isDark
              ? const Color(0xFFC9DCEB)
              : const Color(0xFF3A5164),
          accent: theme.isDark
              ? const Color(0xFF8FB4D1)
              : const Color(0xFF5A758C),
        );
      case DecompRole.prefix:
        return (
          bg: theme.prefix.bg,
          text: theme.prefix.text,
          accent: theme.prefix.text,
        );
      case DecompRole.root:
        return (
          bg: theme.root.bg,
          text: theme.root.text,
          accent: theme.root.text,
        );
      case DecompRole.suffix:
        return (
          bg: theme.suffix.bg,
          text: theme.suffix.text,
          accent: theme.suffix.text,
        );
    }
  }

  List<InlineSpan> _buildHighlightedExampleSpans(
    BuildContext context,
    VocabWord word,
    String sentence,
  ) {
    final theme = context.marshmallow;
    final targets = word.highlightTargets;
    if (targets.isEmpty) {
      return <InlineSpan>[TextSpan(text: sentence)];
    }

    final pattern = targets.map(RegExp.escape).join('|');
    final regex = RegExp(
      '(?<![A-Za-z])($pattern)(?![A-Za-z])',
      caseSensitive: false,
    );

    final spans = <InlineSpan>[];
    var lastEnd = 0;
    for (final match in regex.allMatches(sentence)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: sentence.substring(lastEnd, match.start)));
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: theme.brandSoftBg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              match.group(0)!,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: theme.brandSoftText,
                height: 1.3,
              ),
            ),
          ),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < sentence.length) {
      spans.add(TextSpan(text: sentence.substring(lastEnd)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final settings = ref.watch(appSettingsProvider);
    final tts = ref.read(pronunciationServiceProvider);
    final word = store.wordByKey(widget.wordKey);

    if (word == null) {
      return Scaffold(
        backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
        appBar: AppBar(title: const Text('單字查詢')),
        body: Center(
          child: Text(
            '找不到此單字資料',
            style: TextStyle(color: theme.textSecondary),
          ),
        ),
      );
    }

    final progress = store.progressFor(word.wordKey);
    final levelPalette = theme.levelPalette(word.gsatLevel);
    final phonetic = word.phoneticFor(settings.phoneticNotation);
    final hasEnDef = word.enDefinition != null && word.enDefinition!.isNotEmpty;
    final pieces = decomposeWordLayer(store, word);
    final syllables = splitEnglishSyllables(word.word);

    // Collect family extension words from the word's primary root (or first morpheme)
    final familyWords = <VocabWord>[];
    final seenFamily = <String>{word.wordKey};
    final rootChip = word.morphemes.where((m) => m.type == MorphemeType.root);
    final targetMorphemes =
        rootChip.isNotEmpty ? rootChip : word.morphemes.take(1);
    for (final chip in targetMorphemes) {
      for (final fw in store.wordsForMorpheme(chip.morphemeKey)) {
        if (seenFamily.add(fw.wordKey)) {
          familyWords.add(fw);
        }
      }
    }

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Navigation Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: widget.breadcrumbs.isNotEmpty
                        ? SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: <Widget>[
                                for (final crumb in widget.breadcrumbs) ...<Widget>[
                                  Text(
                                    crumb,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textTertiary,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                    ),
                                    child: Icon(
                                      LucideIcons.arrowRight,
                                      size: 12,
                                      color: theme.textTertiary,
                                    ),
                                  ),
                                ],
                                Text(
                                  word.word,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: theme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Text(
                            '查詢模式',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: theme.textSecondary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  // Switch to Flashcard Mode
                  SquishyTap(
                    pressedScale: 0.94,
                    onTap: () {
                      context.push(
                        '/review',
                        extra: ReviewDeckRequest(
                          title: word.word,
                          deckType: StudyDeckType.customFilter,
                          wordKeys: <String>[word.wordKey],
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.brandSoftBg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            LucideIcons.layers,
                            size: 14,
                            color: theme.brandSoftText,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '字卡模式',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: theme.brandSoftText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Star Toggle
                  SquishyTap(
                    pressedScale: 0.90,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(vocabStoreProvider.notifier)
                          .toggleStar(word.wordKey);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.bgSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.borderSubtle),
                      ),
                      alignment: Alignment.center,
                      child: MarshmallowStarIcon(
                        filled: progress.isStarred,
                        size: 19,
                        color: progress.isStarred
                            ? theme.star.accent
                            : theme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Lookup Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
                children: <Widget>[
                  // 1. Hero Word & Definition Card
                  Container(
                    padding: const EdgeInsets.all(22),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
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
                                          color: levelPalette.bg,
                                          borderRadius: BorderRadius.circular(
                                            MarshmallowRadii.pill,
                                          ),
                                        ),
                                        child: Text(
                                          word.gsatLevel > 0
                                              ? 'Lv.${word.gsatLevel}'
                                              : (word.appendixCategory
                                                      ?.labelZh ??
                                                  '附錄'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: levelPalette.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        word.pos,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: theme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    word.rawHeadword,
                                    style: TextStyle(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      color: theme.textPrimary,
                                      height: 1.15,
                                    ),
                                  ),
                                  if (phonetic != null &&
                                      phonetic.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Text(
                                      phonetic,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: theme.textTertiary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            SquishyTap(
                              pressedScale: 0.90,
                              onTap: () => tts.speakWord(word),
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: theme.brandSoftBg,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  LucideIcons.volume2,
                                  size: 20,
                                  color: theme.brandSoftText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Divider(color: theme.borderSubtle),
                        const SizedBox(height: 14),
                        if (hasEnDef) ...<Widget>[
                          SizedBox(
                            width: 116,
                            child: MarshmallowSlidingSegmented<bool>(
                              height: 30,
                              padding: const EdgeInsets.all(3),
                              fontSize: 12,
                              activeTextColor: theme.brandSoftText,
                              inactiveTextColor: theme.textSecondary,
                              selectedValue: _showEnglishDef,
                              items: const <({
                                bool value,
                                String label,
                                IconData? icon
                              })>[
                                (value: false, label: '繁中', icon: null),
                                (value: true, label: '英英', icon: null),
                              ],
                              onSelected: (v) =>
                                  setState(() => _showEnglishDef = v),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 220),
                          crossFadeState: (_showEnglishDef && hasEnDef)
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: Text(
                            word.zhMeaning,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: theme.textPrimary,
                              height: 1.5,
                            ),
                          ),
                          secondChild: Text(
                            word.enDefinition ?? word.zhMeaning,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: theme.textPrimary,
                              height: 1.55,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 2. Layered Decomposition Section (Tree Diagram + Role Rows)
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
                        Row(
                          children: <Widget>[
                            Icon(
                              LucideIcons.gitBranch,
                              size: 16,
                              color: theme.brandSoftText,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              pieces.isNotEmpty ? '單字拆解' : '音節結構',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: theme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (pieces.isNotEmpty) ...<Widget>[
                          // Recursive Multi-Layer Tree Branch Diagram
                          _WordTreeDiagram(
                            store: store,
                            rootWord: word,
                            pieces: pieces,
                            colorForRole: (role) => _roleColors(theme, role),
                            onTapPiece: (piece) => _openDecompPiece(word, piece),
                          ),
                          const SizedBox(height: 16),
                          // Original GXTRO Vocallow Marshmallow Decomposition Cards (Borderless)
                          ...pieces.map((piece) {
                            final roleCol = _roleColors(theme, piece.role);
                            final linkedLvl = piece.linkedWord?.gsatLevel ?? 0;
                            final linkedLvlPalette = linkedLvl > 0
                                ? theme.levelPalette(linkedLvl)
                                : null;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SquishyTap(
                                pressedScale: 0.98,
                                onTap: () => _openDecompPiece(word, piece),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: roleCol.bg,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Row(
                                              children: <Widget>[
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: roleCol.accent
                                                        .withValues(alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      MarshmallowRadii.pill,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    piece.role.labelZh,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: roleCol.text,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    piece.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: roleCol.text,
                                                    ),
                                                  ),
                                                ),
                                                if (linkedLvlPalette !=
                                                    null) ...<Widget>[
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          linkedLvlPalette.bg,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        MarshmallowRadii.pill,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      'Lv.$linkedLvl',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: linkedLvlPalette
                                                            .text,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              piece.meaningZh,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: roleCol.text
                                                    .withValues(alpha: 0.85),
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (piece.linkedWord != null ||
                                          piece.morphemeKey != null) ...<Widget>[
                                        const SizedBox(width: 8),
                                        Icon(
                                          LucideIcons.chevronRight,
                                          size: 18,
                                          color: roleCol.text
                                              .withValues(alpha: 0.65),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ] else ...<Widget>[
                          // Clean Syllable Breakdown for Atomic Base Words
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              for (var i = 0; i < syllables.length; i++) ...<Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.bgSurfaceSecondary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    syllables[i],
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                ),
                                if (i < syllables.length - 1)
                                  Text(
                                    '·',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: theme.textTertiary,
                                    ),
                                  ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            syllables.length <= 1
                                ? '此字為基礎單音節詞，無須拆解字首字根。'
                                : '此字為基礎核心詞，可依音節節奏輕鬆拼讀記憶。',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTertiary,
                            ),
                          ),
                        ],
                        Builder(
                          builder: (context) {
                            final cleanWord = word.word
                                .replaceAll(RegExp(r'\([^)]*\)'), '')
                                .trim()
                                .toLowerCase();
                            final matchedAffix = cleanWord.length >= 2
                                ? store.morphemes
                                    .cast<MorphemeItem?>()
                                    .firstWhere(
                                      (m) =>
                                          (m!.canonicalForm
                                                  .toLowerCase()
                                                  .replaceAll('-', '')
                                                  .split('/')
                                                  .contains(cleanWord) ||
                                              m.variants.any(
                                                (v) =>
                                                    v
                                                        .toLowerCase()
                                                        .replaceAll('-', '') ==
                                                    cleanWord,
                                              )) &&
                                          (m.type != MorphemeType.root ||
                                              word.morphemes.any(
                                                (wm) =>
                                                    wm.morphemeKey ==
                                                    m.morphemeKey,
                                              )),
                                      orElse: () => null,
                                    )
                                : null;
                            if (matchedAffix == null) {
                              return const SizedBox.shrink();
                            }
                            final affixTypeLabel = switch (matchedAffix.type) {
                              MorphemeType.prefix => '字首',
                              MorphemeType.root => '字根',
                              MorphemeType.suffix => '字尾',
                            };
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: SquishyTap(
                                pressedScale: 0.98,
                                onTap: () => context.push(
                                  '/morpheme/${Uri.encodeComponent(matchedAffix.morphemeKey)}',
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.bgSurfaceSecondary,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        LucideIcons.sparkles,
                                        size: 15,
                                        color: theme.textSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '同時也是$affixTypeLabel ${matchedAffix.canonicalForm}（${matchedAffix.meaningZh}）',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: theme.textSecondary,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        LucideIcons.chevronRight,
                                        size: 15,
                                        color: theme.textTertiary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  // 2b. Bidirectional Derivation Family Card (if any)
                  Builder(
                    builder: (context) {
                      final family = lookupDerivationFamily(store, word);
                      if (family.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 14),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: theme.bgSurface,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.card),
                            border: Border.all(color: theme.borderSubtle),
                            boxShadow: theme.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    LucideIcons.network,
                                    size: 16,
                                    color: theme.brandSoftText,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '衍生詞家族（${family.length} 字）',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ...family.map((member) {
                                final mWord = member.word;
                                final lvlPalette =
                                    theme.levelPalette(mWord.gsatLevel);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: SquishyTap(
                                    pressedScale: 0.98,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => WordDetailScreen(
                                          wordKey: mWord.wordKey,
                                        ),
                                      ),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.bgSurfaceSecondary,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: <Widget>[
                                          if (mWord.gsatLevel > 0) ...<Widget>[
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: lvlPalette.bg,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  MarshmallowRadii.pill,
                                                ),
                                              ),
                                              child: Text(
                                                'Lv.${mWord.gsatLevel}',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: lvlPalette.text,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                          ],
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Row(
                                                  children: <Widget>[
                                                    Text(
                                                      mWord.word,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            theme.textPrimary,
                                                      ),
                                                    ),
                                                    if (mWord.pos
                                                        .isNotEmpty) ...<Widget>[
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        mWord.pos,
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              theme.textTertiary,
                                                        ),
                                                      ),
                                                    ],
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 6,
                                                        vertical: 1.5,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            theme.brandSoftBg,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(
                                                          MarshmallowRadii.pill,
                                                        ),
                                                      ),
                                                      child: Text(
                                                        member.relationLabel,
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: theme
                                                              .brandSoftText,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (member
                                                    .shortZh.isNotEmpty) ...<Widget>[
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    member.shortZh,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          theme.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            LucideIcons.chevronRight,
                                            size: 16,
                                            color: theme.textTertiary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // 3. Example Sentence Card
                  if (word.exampleEn != null &&
                      word.exampleEn!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.bgSurface,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.card),
                        border: Border.all(color: theme.borderSubtle),
                        boxShadow: theme.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                LucideIcons.quote,
                                size: 15,
                                color: theme.brandSoftText,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '學測情境例句',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              SquishyTap(
                                pressedScale: 0.90,
                                onTap: () => tts.speakText(word.exampleEn!),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    LucideIcons.volume2,
                                    size: 16,
                                    color: theme.brandSoftText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: theme.textPrimary,
                                height: 1.6,
                              ),
                              children: _buildHighlightedExampleSpans(
                                context,
                                word,
                                word.exampleEn!,
                              ),
                            ),
                          ),
                          if (word.exampleZh != null &&
                              word.exampleZh!.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: () => setState(
                                () => _showExampleZh = !_showExampleZh,
                              ),
                              child: Text(
                                _showExampleZh
                                    ? word.exampleZh!
                                    : '點擊顯示例句中文翻譯',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: _showExampleZh
                                      ? theme.textSecondary
                                      : theme.brandSoftText,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // 4. Inline 10-Year GSAT Past Exam Quiz Card
                  if (word.examQuestions.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 18),
                    _buildInlineExamCard(context, store, word),
                  ],

                  // 5. Same-Family Extension Words
                  if (familyWords.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.bgSurface,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.card),
                        border: Border.all(color: theme.borderSubtle),
                        boxShadow: theme.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                LucideIcons.puzzle,
                                size: 15,
                                color: theme.brandSoftText,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '單字延伸（${familyWords.length}）',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: familyWords.take(18).map((fw) {
                              return SquishyTap(
                                pressedScale: 0.94,
                                onTap: () => context.push(
                                  '/word/${Uri.encodeComponent(fw.wordKey)}',
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.bgSurfaceSecondary,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(
                                        fw.word,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: theme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 110),
                                        child: Text(
                                          fw.zhMeaning,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: theme.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineExamCard(
    BuildContext context,
    VocabStoreState store,
    VocabWord word,
  ) {
    final theme = context.marshmallow;
    final questions = word.examQuestions;
    final safeIdx = _examIdx.clamp(0, questions.length - 1);
    final q = questions[safeIdx];
    final answered = _pickedExamLabel != null;

    return Container(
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
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
                child: Text(
                  '${q.examYear} 學測 · 第 ${q.questionNo} 題',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: theme.brandSoftText,
                  ),
                ),
              ),
              const Spacer(),
              Builder(
                builder: (context) {
                  final ep = store.examProgressFor(q.examId);
                  final notifier = ref.read(vocabStoreProvider.notifier);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      SquishyTap(
                        pressedScale: 0.85,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          notifier.toggleExamStar(q.examId);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: MarshmallowStarIcon(
                            filled: ep.isStarred,
                            size: 18,
                            color: ep.isStarred
                                ? theme.star.accent
                                : theme.textTertiary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      SquishyTap(
                        pressedScale: 0.85,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          notifier.toggleExamArchive(q.examId);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            ep.isArchived
                                ? LucideIcons.archiveRestore
                                : LucideIcons.archive,
                            size: 16,
                            color: ep.isArchived
                                ? theme.known.text
                                : theme.textTertiary,
                          ),
                        ),
                      ),
                      if (questions.length > 1) ...<Widget>[
                        const SizedBox(width: 8),
                        SquishyTap(
                          onTap: () => setState(() {
                            _examIdx = (safeIdx + 1) % questions.length;
                            _pickedExamLabel = null;
                          }),
                          child: Text(
                            '換下一題 (${safeIdx + 1}/${questions.length})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.brandSoftText,
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.bgSurfaceSecondary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              q.stemEn,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.textPrimary,
                height: 1.55,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...q.options.map((opt) {
            final isPicked = _pickedExamLabel == opt.label;
            final isRight = opt.label == q.answerLabel;
            final matched =
                answered ? lookupVocabWordBySurface(store, opt.word) : null;
            Color bg = theme.bgSurfaceSecondary;
            Color fg = theme.textPrimary;
            if (answered) {
              if (isRight) {
                bg = theme.known.bg;
                fg = theme.known.text;
              } else if (isPicked && !isRight) {
                bg = theme.unknown.bg;
                fg = theme.unknown.text;
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SquishyTap(
                pressedScale: 0.98,
                onTap: () {
                  if (!answered) {
                    setState(() => _pickedExamLabel = opt.label);
                  } else if (matched != null && matched.wordKey != word.wordKey) {
                    context.push(
                      '/word/${Uri.encodeComponent(matched.wordKey)}',
                    );
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      Text(
                        '(${opt.label})',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              opt.word,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                            if (answered &&
                                matched != null &&
                                matched.zhMeaning.isNotEmpty)
                              Text(
                                matched.zhMeaning,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: fg.withValues(alpha: 0.8),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (answered &&
                          matched != null &&
                          matched.wordKey != word.wordKey)
                        Icon(
                          LucideIcons.arrowUpRight,
                          size: 15,
                          color: fg.withValues(alpha: 0.75),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Recursive multi-layer branching tree diagram
/// (e.g. `convenience` -> `convenient` -> `convene` -> `con` / `ven`).
class _WordTreeDiagram extends StatelessWidget {
  const _WordTreeDiagram({
    required this.store,
    required this.rootWord,
    required this.pieces,
    required this.colorForRole,
    required this.onTapPiece,
  });

  final VocabStoreState store;
  final VocabWord rootWord;
  final List<WordDecompPiece> pieces;
  final ({Color bg, Color text, Color accent}) Function(DecompRole role)
      colorForRole;
  final ValueChanged<WordDecompPiece> onTapPiece;

  double _estimateSubtreeHeight(
    WordDecompPiece piece,
    int depth,
    Set<String> visited,
  ) {
    final linked = piece.linkedWord;
    if (linked == null || depth >= 3 || visited.contains(linked.wordKey)) {
      return 38.0;
    }
    final nextVisited = <String>{...visited, linked.wordKey};
    final children = decomposeWordLayer(store, linked);
    if (children.isEmpty) return 38.0;
    var sum = 0.0;
    for (final c in children) {
      sum += _estimateSubtreeHeight(c, depth + 1, nextVisited);
    }
    return math.max(38.0, sum);
  }

  Widget _buildPieceNode(
    BuildContext context,
    WordDecompPiece piece,
    int depth,
    Set<String> visited,
  ) {
    final theme = context.marshmallow;
    final c = colorForRole(piece.role);
    final canTap = piece.linkedWord != null || piece.morphemeKey != null;
    final linkedLvl = piece.linkedWord?.gsatLevel ?? 0;
    final lvlPalette = linkedLvl > 0 ? theme.levelPalette(linkedLvl) : null;

    final pill = Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: SquishyTap(
        enabled: canTap,
        pressedScale: 0.95,
        onTap: canTap ? () => onTapPiece(piece) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: theme.bgSurface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                piece.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: c.accent,
                ),
              ),
              if (lvlPalette != null) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: lvlPalette.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Text(
                    'Lv.$linkedLvl',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: lvlPalette.text,
                    ),
                  ),
                ),
              ],
              if (canTap) ...<Widget>[
                const SizedBox(width: 4),
                Icon(
                  LucideIcons.chevronRight,
                  size: 13,
                  color: c.accent.withValues(alpha: 0.7),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    final linked = piece.linkedWord;
    if (linked == null || depth >= 3 || visited.contains(linked.wordKey)) {
      return pill;
    }

    final nextVisited = <String>{...visited, linked.wordKey};
    final subPieces = decomposeWordLayer(store, linked);
    if (subPieces.isEmpty) return pill;

    final childHeights = subPieces
        .map((sp) => _estimateSubtreeHeight(sp, depth + 1, nextVisited))
        .toList();
    final totalHeight = childHeights.fold<double>(0.0, (a, b) => a + b);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        pill,
        SizedBox(
          width: 32,
          height: math.max(44.0, totalHeight),
          child: CustomPaint(
            painter: _TreeBranchPainter(
              childHeights: childHeights,
              lineColor: theme.textTertiary.withValues(alpha: 0.42),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: subPieces
              .map((sp) => _buildPieceNode(context, sp, depth + 1, nextVisited))
              .toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final initialVisited = <String>{rootWord.wordKey};
    final rootChildHeights = pieces
        .map((p) => _estimateSubtreeHeight(p, 1, initialVisited))
        .toList();
    final totalHeight = rootChildHeights.fold<double>(0.0, (a, b) => a + b);
    final levelLabel =
        rootWord.gsatLevel > 0 ? 'Lv.${rootWord.gsatLevel}' : '附錄';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: theme.bgSurfaceSecondary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  rootWord.word,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.bgSurface,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Text(
                    levelLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: theme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(
              width: 36,
              height: math.max(52.0, totalHeight),
              child: CustomPaint(
                painter: _TreeBranchPainter(
                  childHeights: rootChildHeights,
                  lineColor: theme.textTertiary.withValues(alpha: 0.45),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: pieces
                  .map((p) => _buildPieceNode(context, p, 1, initialVisited))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _TreeBranchPainter extends CustomPainter {
  const _TreeBranchPainter({
    required this.childHeights,
    required this.lineColor,
  });

  final List<double> childHeights;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (childHeights.isEmpty) return;
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final startY = size.height / 2;
    final sumHeights = childHeights.fold<double>(0.0, (a, b) => a + b);
    var acc = 0.0;
    for (final h in childHeights) {
      final targetY = sumHeights <= 0
          ? startY
          : ((acc + h / 2) / sumHeights) * size.height;
      acc += h;
      final path = Path()
        ..moveTo(4, startY)
        ..cubicTo(
          size.width * 0.45,
          startY,
          size.width * 0.55,
          targetY,
          size.width - 4,
          targetY,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TreeBranchPainter oldDelegate) =>
      oldDelegate.childHeights.length != childHeights.length ||
      oldDelegate.lineColor != lineColor;
}
