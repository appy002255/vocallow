import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/vocab_models.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/add_to_list_sheet.dart';
import '../../widgets/word_list_transfer_sheets.dart';
import '../../widgets/animated_count_text.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/pwa_install_banner.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/star_icon.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.initialImportCode});

  final String? initialImportCode;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _handledImportCode;

  @override
  void initState() {
    super.initState();
    _maybeOpenImportFromUrl();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialImportCode != oldWidget.initialImportCode) {
      _maybeOpenImportFromUrl();
    }
  }

  void _maybeOpenImportFromUrl() {
    final code = widget.initialImportCode?.trim() ?? '';
    if (code.isEmpty || code == _handledImportCode) return;
    // Wait until vocabulary dictionary finishes loading on cold Web launches,
    // otherwise VL2 share codes decode against an empty list.
    final wordsReady = ref.read(vocabStoreProvider).words.isNotEmpty;
    if (!wordsReady) return;
    _handledImportCode = code;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showImportWordListSheet(context, initialRawText: code);
    });
  }

  String _greetingByHour() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '早安，準備衝學測';
    if (hour < 18) return '午安，維持複習手感';
    return '晚安，睡前輕鬆複習';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(vocabStoreProvider.notifier);

    if (store.words.isNotEmpty) {
      _maybeOpenImportFromUrl();
    }

    final dailyGoal = settings.dailyGoal;
    final todayDone = store.todayReviewedCount;
    final progress = (todayDone / dailyGoal).clamp(0.0, 1.0);
    final remaining = math.max(0, dailyGoal - todayDone);

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          children: <Widget>[
            // Top Brand & Greeting Row
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'GXTRO Vocallow',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.textTertiary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _greetingByHour(),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                // Streak Pill (Buttercream, borderless, tappable for big-number popup)
                SquishyTap(
                  pressedScale: 0.96,
                  onTap: () => _showStreakDialog(
                    context,
                    streak: store.streakDays,
                    counts: store.weeklyReviewCounts,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: theme.star.bg,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          LucideIcons.flame,
                          size: 16,
                          color: theme.star.text,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${store.streakDays} 天',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.star.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Web-only dismissible PWA Install Guide Banner (auto-hidden when installed)
            const PwaInstallBanner(),

            // Hero Daily Goal Card
            StudioGlassCard(
              clear: theme.isGlass,
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '今日目標進度',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.bgSurfaceSecondary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: AnimatedCountText(
                          value: todayDone,
                          suffix: ' / $dailyGoal 字',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      _ProgressRing(
                        progress: progress,
                        size: 74,
                        strokeWidth: 8,
                        trackColor: theme.bgSurfaceSecondary,
                        progressColor: theme.known.accent,
                        centerText: '${(progress * 100).round()}%',
                        centerTextColor: theme.known.text,
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              remaining > 0
                                  ? '還差 $remaining 字達成今日目標'
                                  : '今日目標已達標，繼續加碼複習吧',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: theme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Daily Mix Level Selector (Lv.1 - Lv.6 multi-select, borderless)
                  Row(
                    children: <Widget>[
                      Text(
                        '複習級數',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.textTertiary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: List<Widget>.generate(6, (idx) {
                            final lvl = idx + 1;
                            final selected =
                                settings.dailyMixLevels.contains(lvl);
                            final palette = theme.levelPalette(lvl);
                            return SquishyTap(
                              pressedScale: 0.92,
                              onTap: () => ref
                                  .read(appSettingsProvider.notifier)
                                  .toggleDailyMixLevel(lvl),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.bg
                                      : theme.bgSurfaceSecondary,
                                  borderRadius: BorderRadius.circular(
                                    MarshmallowRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  'Lv.$lvl',
                                  style: TextStyle(
                                    fontSize: 11,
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
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Primary CTA Pill (unified layout across all themes)
                  SizedBox(
                    width: double.infinity,
                    child: SquishyTap(
                      onTap: () {
                        final deck = notifier.buildDailyMixDeck(
                          limit: settings.dailyGoal,
                        );
                        context.push('/review', extra: deck);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          color: theme.brandPrimary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                          boxShadow: theme.ctaGlowShadow,
                        ),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(
                                LucideIcons.play,
                                size: 18,
                                color: theme.brandOnPrimary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                remaining > 0
                                    ? '繼續複習今日牌組'
                                    : '開始加碼複習牌組',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: theme.brandOnPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04, end: 0),

            const SizedBox(height: 20),

            // My Custom Word Lists (horizontal strip)
            _MyWordListsStrip(
              starredCount: store.progressByKey.values
                  .where((p) => p.isStarred)
                  .length,
            ),

            const SizedBox(height: 24),

            // Quick Review Bento Row
            Text(
              '快速複習入口',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _BentoShortcutCard(
                    iconWidget: MarshmallowStarIcon(
                      filled: true,
                      size: 17,
                      color: theme.star.text,
                    ),
                    title: '重點單字',
                    subtitle: '${store.totalStarredCount} 字待複習',
                    countText: '${store.totalStarredCount}',
                    badgeText: '精選複習',
                    bgColor: theme.star.bg,
                    borderColor: Colors.transparent,
                    accentColor: theme.star.text,
                    onTap: () {
                      final deck = notifier.buildStarredDeck();
                      if (deck.wordKeys.isEmpty) {
                        context.go('/library?status=starred');
                      } else {
                        context.push('/review', extra: deck);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _BentoShortcutCard(
                    icon: LucideIcons.rotateCcw,
                    title: '未學與待加強',
                    subtitle: '${store.unlearnedAndLearningCount} 字',
                    countText: '${store.unlearnedAndLearningCount}',
                    badgeText: '題庫總量',
                    inverted: true,
                    bgColor: theme.unknown.bg,
                    borderColor: Colors.transparent,
                    accentColor: theme.unknown.text,
                    onTap: () {
                      final deck = notifier.buildUnlearnedDeck();
                      if (deck.wordKeys.isEmpty) {
                        context.go('/library');
                      } else {
                        context.push('/review', extra: deck);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Random Quiz & Exam Vault Entry Card (Borderless)
            SquishyTap(
              pressedScale: 0.97,
              onTap: () => context.push('/quiz'),
              child: StudioGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                fallbackColor: theme.brandSoftBg,
                fallbackBorder: Border.all(color: Colors.transparent),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.isGlass
                            ? theme.textPrimary.withValues(alpha: 0.08)
                            : theme.bgSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        LucideIcons.fileCheck2,
                        size: 20,
                        color: theme.isGlass
                            ? theme.textPrimary
                            : theme.brandSoftText,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        '考題測驗與題庫歸檔',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: theme.isGlass
                              ? theme.textPrimary
                              : theme.brandSoftText,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: theme.isGlass
                          ? theme.textPrimary
                          : theme.brandSoftText,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            // High-Frequency Past-Exam Sprint Entry Card (Lv.3–6)
            SquishyTap(
              pressedScale: 0.97,
              onTap: () {
                final deck = notifier.buildHighFreqDeck();
                if (deck.wordKeys.isEmpty) {
                  context.go('/library?status=high_freq');
                } else {
                  context.push('/review', extra: deck);
                }
              },
              child: StudioGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 15,
                ),
                fallbackColor: theme.bgSurface,
                fallbackBorder: Border.all(color: Colors.transparent),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.isGlass
                            ? theme.textPrimary.withValues(alpha: 0.08)
                            : theme.bgSurfaceSecondary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: MarshmallowSparklesIcon(
                        size: 19,
                        color: theme.brandSoftText,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '歷屆高頻衝刺',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Lv.3–6 · ${store.unlearnedHighFreqCount} 字待加強',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: theme.textTertiary,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 26),

            // GSAT Level 1-6 Progress Ring Grid
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '學測級數進度',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => context.go('/library'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.only(left: 8, top: 4, bottom: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: theme.brandSoftText,
                  ),
                  label: Text(
                    '看全部',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.brandSoftText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 6,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isWide ? 6 : 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: isWide ? 0.88 : 0.90,
                  ),
                  itemBuilder: (context, index) {
                    final level = index + 1;
                    final palette = theme.levelPalette(level);
                    final ratio = store.levelProgressRatio(level);
                    final count = store.wordsForLevel(level).length;

                    return _LevelRingCard(
                      level: level,
                      wordCount: count,
                      ratio: ratio,
                      isCoreHighlight: level == 4,
                      badgeBg: palette.bg,
                      badgeText: palette.text,
                      onTap: () {
                        final deck = notifier.buildLevelDeck(level);
                        if (deck.wordKeys.isNotEmpty) {
                          context.push('/review', extra: deck);
                        }
                      },
                      onBrowseList: () => context.go('/library?level=$level'),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoShortcutCard extends StatelessWidget {
  const _BentoShortcutCard({
    this.icon,
    this.iconWidget,
    required this.title,
    required this.subtitle,
    this.countText,
    this.badgeText,
    this.inverted = false,
    required this.bgColor,
    required this.borderColor,
    required this.accentColor,
    required this.onTap,
  });

  final IconData? icon;
  final Widget? iconWidget;
  final String title;
  final String subtitle;
  final String? countText;
  final String? badgeText;
  final bool inverted;
  final Color bgColor;
  final Color borderColor;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    if (theme.isGlass) {
      final fg = inverted ? theme.textInverse : theme.textPrimary;
      final muted = inverted
          ? theme.textInverse.withValues(alpha: 0.72)
          : theme.textSecondary;
      return SquishyTap(
        onTap: onTap,
        child: StudioGlassCard(
          inverted: inverted,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: muted,
                    ),
                  ),
                  Icon(LucideIcons.arrowUpRight, size: 15, color: muted),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text(
                    countText ?? subtitle,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: fg,
                    ),
                  ),
                  if (badgeText != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: inverted
                            ? theme.textInverse.withValues(alpha: 0.14)
                            : theme.known.bg,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        badgeText!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: inverted ? fg : theme.known.accent,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return SquishyTap(
      onTap: onTap,
      child: StudioGlassCard(
        clear: true,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        fallbackColor: bgColor,
        fallbackBorder: Border.all(color: borderColor),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (iconWidget != null)
                  iconWidget!
                else if (icon != null)
                  Icon(icon, size: 16, color: accentColor),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: accentColor.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelRingCard extends StatelessWidget {
  const _LevelRingCard({
    required this.level,
    required this.wordCount,
    required this.ratio,
    required this.isCoreHighlight,
    required this.badgeBg,
    required this.badgeText,
    required this.onTap,
    required this.onBrowseList,
  });

  final int level;
  final int wordCount;
  final double ratio;
  final bool isCoreHighlight;
  final Color badgeBg;
  final Color badgeText;
  final VoidCallback onTap;
  final VoidCallback onBrowseList;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;

    return SquishyTap(
      onTap: onTap,
      child: StudioGlassCard(
        borderRadius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        fallbackBorder: Border.all(
          color: theme.isDark ? theme.rimHighlightColor : theme.borderSubtle,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Lv.$level',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: badgeText,
                  ),
                ),
                if (isCoreHighlight) ...<Widget>[
                  const SizedBox(width: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: badgeText,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            _ProgressRing(
              progress: ratio,
              size: 50,
              strokeWidth: 5.5,
              trackColor: theme.bgSurfaceSecondary,
              progressColor: badgeText,
              centerText: '${(ratio * 100).round()}%',
              centerTextColor: theme.textPrimary,
              fontSize: 12,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.progress,
    required this.size,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
    required this.centerText,
    required this.centerTextColor,
    this.fontSize = 15,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;
  final String centerText;
  final Color centerTextColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: target),
      duration: const Duration(milliseconds: 520),
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      builder: (context, animatedProgress, _) {
        final pct = (animatedProgress * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              SizedBox(
                width: size,
                height: size,
                child: CustomPaint(
                  painter: _ProgressRingPainter(
                    progress: animatedProgress,
                    strokeWidth: strokeWidth,
                    trackColor: trackColor,
                    progressColor: progressColor,
                  ),
                ),
              ),
              Text(
                '$pct%',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  color: centerTextColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final arcPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}

void _showStreakDialog(
  BuildContext context, {
  required int streak,
  required List<int> counts,
}) {
  const milestones = <int>[7, 14, 30, 60, 100, 180, 365];
  final nextMilestone = milestones.firstWhere(
    (m) => m > streak,
    orElse: () => ((streak ~/ 100) + 1) * 100,
  );
  final remainingDays = nextMilestone - streak;
  const weekdayLabels = <String>['一', '二', '三', '四', '五', '六', '日'];

  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.50),
    elevation: 0,
    builder: (sheetContext) {
      final theme = sheetContext.marshmallow;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: StudioGlassCard(
                borderRadius: MarshmallowRadii.sheet,
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
                fallbackColor: theme.bgSurfaceElevated,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.borderStrong,
                        borderRadius: BorderRadius.circular(
                          MarshmallowRadii.pill,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          '$streak',
                          style: TextStyle(
                            fontSize: 56,
                            height: 1.1,
                            letterSpacing: -1.1,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '天',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '距離下一里程碑「$nextMilestone 天」還差 $remainingDays 天',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: List<Widget>.generate(7, (i) {
                        final studied = i < counts.length && counts[i] > 0;
                        final isToday = i == 6;
                        return Expanded(
                          child: Column(
                            children: <Widget>[
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: studied
                                      ? theme.known.accent
                                      : (isToday
                                          ? theme.star.bg
                                          : theme.bgSurfaceSecondary),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: studied
                                    ? Icon(
                                        LucideIcons.check,
                                        size: 16,
                                        color: theme.textInverse,
                                      )
                                    : Text(
                                        isToday ? '今' : '·',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: isToday
                                              ? theme.star.text
                                              : theme.textTertiary,
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                weekdayLabels[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isToday
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isToday
                                      ? theme.textPrimary
                                      : theme.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: SquishyTap(
                        pressedScale: 0.96,
                        onTap: () => Navigator.of(sheetContext).pop(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            color: theme.brandPrimary,
                            borderRadius: BorderRadius.circular(
                              MarshmallowRadii.pill,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '繼續保持',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: theme.brandOnPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MyWordListsStrip extends ConsumerStatefulWidget {
  const _MyWordListsStrip({required this.starredCount});

  final int starredCount;

  @override
  ConsumerState<_MyWordListsStrip> createState() => _MyWordListsStripState();
}

class _MyWordListsStripState extends ConsumerState<_MyWordListsStrip> {
  String? _draggingListId;
  String? _hoverTargetListId;
  bool _hoverDelete = false;

  Future<void> _confirmDeleteList(
    BuildContext context,
    WordListModel list,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) {
        final theme = ctx.marshmallow;
        return AlertDialog(
          backgroundColor: theme.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            '刪除清單',
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            '確定要刪除「${list.name}」嗎？',
            style: TextStyle(
              color: theme.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                '取消',
                style: TextStyle(color: theme.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: theme.unknown.bg,
                foregroundColor: theme.unknown.text,
                elevation: 0,
              ),
              child: const Text(
                '刪除',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      final lists = ref.read(wordListsProvider);
      final originalIndex = lists.indexWhere((l) => l.id == list.id);
      if (originalIndex < 0) return;

      final notifier = ref.read(wordListsProvider.notifier);
      await notifier.deleteList(list.id);
      if (!context.mounted) return;

      final theme = context.marshmallow;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
          duration: const Duration(seconds: 5),
          backgroundColor: theme.bgSurfaceElevated,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Text(
            '已刪除清單「${list.name}」',
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          action: SnackBarAction(
            label: '復原',
            textColor: theme.brandSoftText,
            onPressed: () {
              notifier.restoreListAt(list, originalIndex);
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final lists = ref.watch(wordListsProvider);
    final isDragging = _draggingListId != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              '我的清單',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const Spacer(),
            SquishyTap(
              onTap: () => showImportWordListSheet(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    MarshmallowUploadIcon(
                      size: 13.5,
                      color: theme.brandSoftText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '匯入',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.brandSoftText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            SquishyTap(
              onTap: () => showCreateWordListDialog(context, ref),
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 6,
                  top: 4,
                  bottom: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    MarshmallowPlusIcon(
                      size: 13.5,
                      color: theme.brandSoftText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '建立',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.brandSoftText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 84,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: <Widget>[
                _ListStripCard(
                  iconWidget: MarshmallowStarIcon(
                    filled: false,
                    size: 18,
                    color: theme.star.accent,
                  ),
                  title: '收藏單字',
                  countLabel: '${widget.starredCount} 字',
                  onTap: () => context.push('/library?status=starred'),
                ),
                const SizedBox(width: 10),
                for (var i = 0; i < lists.length; i++) ...<Widget>[
                  DragTarget<String>(
                    onWillAcceptWithDetails: (details) {
                      final accept = details.data != lists[i].id;
                      if (accept && _hoverTargetListId != lists[i].id) {
                        setState(() => _hoverTargetListId = lists[i].id);
                      }
                      return accept;
                    },
                    onLeave: (_) {
                      if (_hoverTargetListId == lists[i].id) {
                        setState(() => _hoverTargetListId = null);
                      }
                    },
                    onAcceptWithDetails: (details) {
                      final fromIdx =
                          lists.indexWhere((l) => l.id == details.data);
                      if (fromIdx >= 0 && fromIdx != i) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(wordListsProvider.notifier)
                            .reorderLists(fromIdx, i);
                      }
                      setState(() => _hoverTargetListId = null);
                    },
                    builder: (context, candidateData, _) {
                      final list = lists[i];
                      final isHovered = _hoverTargetListId == list.id &&
                          candidateData.isNotEmpty;
                      final card = _ListStripCard(
                        iconWidget: MarshmallowBookmarkIcon(
                          filled: false,
                          size: 18,
                          color: theme.brandPrimary,
                        ),
                        title: list.name,
                        countLabel: '${list.count} 字',
                        highlighted: isHovered,
                        onTap: () => context
                            .push('/lists/${Uri.encodeComponent(list.id)}'),
                      );
                      return LongPressDraggable<String>(
                        data: list.id,
                        delay: const Duration(milliseconds: 260),
                        onDragStarted: () {
                          HapticFeedback.mediumImpact();
                          setState(() => _draggingListId = list.id);
                        },
                        onDragEnd: (_) {
                          if (mounted) {
                            setState(() {
                              _draggingListId = null;
                              _hoverTargetListId = null;
                              _hoverDelete = false;
                            });
                          }
                        },
                        feedback: Material(
                          color: Colors.transparent,
                          child: Transform.scale(
                            scale: 1.05,
                            child: Opacity(opacity: 0.94, child: card),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.30,
                          child: card,
                        ),
                        child: card,
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                ],
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: isDragging
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: DragTarget<String>(
                    onWillAcceptWithDetails: (_) {
                      if (!_hoverDelete) {
                        setState(() => _hoverDelete = true);
                      }
                      return true;
                    },
                    onLeave: (_) {
                      if (_hoverDelete) {
                        setState(() => _hoverDelete = false);
                      }
                    },
                    onAcceptWithDetails: (details) {
                      final target = lists
                          .where((l) => l.id == details.data)
                          .firstOrNull;
                      setState(() {
                        _draggingListId = null;
                        _hoverTargetListId = null;
                        _hoverDelete = false;
                      });
                      if (target != null) {
                        HapticFeedback.heavyImpact();
                        _confirmDeleteList(context, target);
                      }
                    },
                    builder: (context, candidateData, _) {
                      final active = _hoverDelete || candidateData.isNotEmpty;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 42,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: active
                              ? theme.unknown.bg
                              : theme.bgSurfaceSecondary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            MarshmallowTrashIcon(
                              size: 15,
                              color: active
                                  ? theme.unknown.text
                                  : theme.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              active ? '放開以刪除清單' : '拖曳至此刪除',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? theme.unknown.text
                                    : theme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _ListStripCard extends StatelessWidget {
  const _ListStripCard({
    required this.iconWidget,
    required this.title,
    required this.countLabel,
    required this.onTap,
    this.highlighted = false,
  });

  final Widget iconWidget;
  final String title;
  final String countLabel;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 142,
        height: 84,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: highlighted ? theme.brandSoftBg : theme.bgSurface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            iconWidget,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  countLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
