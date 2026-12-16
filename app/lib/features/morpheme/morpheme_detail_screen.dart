import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/vocab_models.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/squishy_tap.dart';

class MorphemeDetailScreen extends ConsumerStatefulWidget {
  const MorphemeDetailScreen({
    super.key,
    required this.morphemeKey,
  });

  final String morphemeKey;

  @override
  ConsumerState<MorphemeDetailScreen> createState() =>
      _MorphemeDetailScreenState();
}

class _MorphemeDetailScreenState extends ConsumerState<MorphemeDetailScreen> {
  bool _unlearnedOnly = false;

  String _typeEnglishLabel(MorphemeType type) {
    switch (type) {
      case MorphemeType.prefix:
        return 'Prefix';
      case MorphemeType.root:
        return 'Root';
      case MorphemeType.suffix:
        return 'Suffix';
    }
  }

  String? _originLabelZh(String? raw) {
    final s = raw?.trim();
    if (s == null || s.isEmpty) return null;
    final lower = s.toLowerCase();
    if (lower.contains('french') && lower.contains('latin')) return '拉丁 / 法語來源';
    if (lower.contains('french')) return '法語來源';
    if (lower.contains('greek') && lower.contains('latin')) return '拉丁 / 希臘語源';
    if (lower.contains('greek')) return '希臘語源';
    if (lower.contains('old english') && lower.contains('latin')) {
      return '古英語 / 拉丁';
    }
    if (lower.contains('old english') || lower.contains('middle english')) {
      return '古英語來源';
    }
    if (lower.contains('italian')) return '義大利 / 拉丁語源';
    if (lower.contains('latin')) return '拉丁語源';
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final tts = ref.read(pronunciationServiceProvider);
    final morpheme = store.morphemeByKey(widget.morphemeKey);

    if (morpheme == null) {
      return Scaffold(
        backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
        appBar: AppBar(title: const Text('同源字族')),
        body: Center(
          child: Text(
            '找不到此字首／字根資料',
            style: TextStyle(color: theme.textSecondary),
          ),
        ),
      );
    }

    final palette = switch (morpheme.type) {
      MorphemeType.prefix => theme.prefix,
      MorphemeType.root => theme.root,
      MorphemeType.suffix => theme.suffix,
    };

    final allFamilyWords = store.wordsForMorpheme(morpheme.morphemeKey);
    final learnedCount = allFamilyWords
        .where(
          (w) =>
              store.progressFor(w.wordKey).status == WordLearningStatus.learned,
        )
        .length;
    final ratio =
        allFamilyWords.isEmpty ? 0.0 : learnedCount / allFamilyWords.length;

    final visibleWords = _unlearnedOnly
        ? allFamilyWords
            .where(
              (w) =>
                  store.progressFor(w.wordKey).status !=
                  WordLearningStatus.learned,
            )
            .toList()
        : allFamilyWords;

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Bar (Borderless Marshmallow)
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.bg,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      '${morpheme.type.labelZh} ${_typeEnglishLabel(morpheme.type)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: palette.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.bgSurfaceSecondary,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      '學測字族',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                  if (_originLabelZh(morpheme.origin) case final originZh?) ...<Widget>[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.bgSurfaceSecondary,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      child: Text(
                        originZh,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: <Widget>[
                  // Morpheme Hero Card (Borderless soft surface)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: theme.bgSurface,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                      boxShadow: theme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          morpheme.canonicalForm,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: palette.text,
                            height: 1.15,
                          ),
                        ),
                        if (morpheme.variants.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            '常見拼法：${morpheme.variants.join(' / ')}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.textTertiary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Divider(color: theme.borderSubtle),
                        const SizedBox(height: 12),
                        Text(
                          morpheme.meaningZh,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                        if (morpheme.meaningEn != null &&
                            morpheme.meaningEn!.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 3),
                          Text(
                            morpheme.meaningEn!,
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.textSecondary,
                            ),
                          ),
                        ],
                        if (morpheme.memoryTip != null &&
                            morpheme.memoryTip!.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: palette.bg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              morpheme.memoryTip!,
                              style: TextStyle(
                                fontSize: 13,
                                color: palette.text,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                        Builder(
                          builder: (context) {
                            final forms = <String>{
                              ...morpheme.canonicalForm
                                  .toLowerCase()
                                  .replaceAll('-', '')
                                  .split('/'),
                              ...morpheme.variants.map(
                                (v) => v.toLowerCase().replaceAll('-', ''),
                              ),
                            }.where((f) => f.length >= 2).toSet();
                            final matchedWord = store.words
                                .cast<VocabWord?>()
                                .firstWhere(
                                  (w) =>
                                      forms.contains(w!.word.toLowerCase()) &&
                                      (morpheme.type != MorphemeType.root ||
                                          w.morphemes.any(
                                            (m) =>
                                                m.morphemeKey ==
                                                morpheme.morphemeKey,
                                          )),
                                  orElse: () => null,
                                );
                            if (matchedWord == null) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: SquishyTap(
                                pressedScale: 0.98,
                                onTap: () => context.push(
                                  '/word/${Uri.encodeComponent(matchedWord.wordKey)}',
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.bgSurfaceSecondary,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        LucideIcons.bookOpen,
                                        size: 15,
                                        color: theme.textSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '「${matchedWord.word}」同時也是獨立單字（${matchedWord.zhMeaning}）',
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
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              '字族掌握進度',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.textTertiary,
                              ),
                            ),
                            Text(
                              '$learnedCount / ${allFamilyWords.length} 字',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: palette.text,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 7,
                            backgroundColor: theme.bgSurfaceSecondary,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(palette.text),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Same-Family Word List Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '同源字族（${allFamilyWords.length} 字）',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      SquishyTap(
                        onTap: () =>
                            setState(() => _unlearnedOnly = !_unlearnedOnly),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _unlearnedOnly
                                ? theme.brandSoftBg
                                : theme.bgSurfaceSecondary,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.pill),
                          ),
                          child: Text(
                            _unlearnedOnly ? '只看未學 ✓' : '全部顯示',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _unlearnedOnly
                                  ? theme.brandSoftText
                                  : theme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  ...visibleWords.map((w) {
                    final lvlPalette = theme.levelPalette(w.gsatLevel);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SquishyTap(
                        pressedScale: 0.98,
                        onTap: () => context.push(
                          '/word/${Uri.encodeComponent(w.wordKey)}',
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: theme.bgSurface,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.item),
                            border: Border.all(color: theme.borderSubtle),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Row(
                                  children: <Widget>[
                                    Flexible(
                                      child: Text(
                                        w.word,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: theme.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (w.gsatLevel > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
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
                                          'Lv.${w.gsatLevel}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: lvlPalette.text,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              SquishyTap(
                                pressedScale: 0.88,
                                onTap: () => tts.speakWord(w),
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Icon(
                                    LucideIcons.volume2,
                                    size: 17,
                                    color: theme.textTertiary,
                                  ),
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

            // Bottom Sticky CTA: Study this family in Flashcard Mode
            if (allFamilyWords.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: SquishyTap(
                    onTap: () {
                      final deck = ref
                          .read(vocabStoreProvider.notifier)
                          .buildMorphemeDeck(
                            morpheme.morphemeKey,
                            unlearnedOnly: _unlearnedOnly,
                          );
                      if (deck.wordKeys.isEmpty) return;
                      context.push('/review', extra: deck);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: theme.brandPrimary,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                        boxShadow: theme.ctaGlowShadow,
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            LucideIcons.layers,
                            size: 16,
                            color: theme.brandOnPrimary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '用字卡模式複習這組字族（${visibleWords.length} 字）',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: theme.brandOnPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
