import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/add_to_list_sheet.dart';
import '../../widgets/animated_count_text.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/pwa_install_banner.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/star_icon.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greetingByHour() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '早安，準備衝學測';
    if (hour < 18) return '午安，維持複習手感';
    return '晚安，睡前輕鬆複習';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(vocabStoreProvider.notifier);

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
                  if (theme.isGlass) ...<Widget>[
                    Text(
                      "TODAY'S FOCUS",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: theme.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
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
                  if (theme.isGlass)
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: SquishyTap(
                            onTap: () {
                              final deck = notifier.buildDailyMixDeck(
                                limit: settings.dailyGoal,
                              );
                              context.push('/review', extra: deck);
                            },
                            child: Container(
                              height: 46,
                              padding: const EdgeInsets.only(left: 16, right: 6),
                              decoration: BoxDecoration(
                                color: theme.bgSurface,
                                borderRadius: BorderRadius.circular(
                                  MarshmallowRadii.pill,
                                ),
                                border: Border.all(color: theme.borderSubtle),
                                boxShadow: theme.cardShadow,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Text(
                                    remaining > 0 ? '繼續複習今日牌組' : '開始加碼複習',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: theme.brandPrimary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      LucideIcons.arrowUpRight,
                                      size: 16,
                                      color: theme.brandOnPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        StudioGlassCard(
                          inverted: true,
                          borderRadius: 16,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '今日進度',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      theme.textInverse.withValues(alpha: 0.72),
                                ),
                              ),
                              Text(
                                remaining > 0 ? '剩 $remaining 字' : '已達標',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textInverse,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  else
                    // Primary Lavender CTA Pill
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

class _MyWordListsStrip extends ConsumerWidget {
  const _MyWordListsStrip({required this.starredCount});

  final int starredCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.marshmallow;
    final lists = ref.watch(wordListsProvider);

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
              onTap: () => showCreateWordListDialog(context, ref),
              child: Text(
                '＋ 建立清單',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.brandSoftText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 82,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              _ListStripCard(
                icon: LucideIcons.star,
                iconColor: theme.star.accent,
                title: '收藏單字',
                countLabel: '$starredCount 字',
                onTap: () => context.push('/library?status=starred'),
              ),
              const SizedBox(width: 10),
              for (final list in lists) ...<Widget>[
                _ListStripCard(
                  icon: LucideIcons.bookmark,
                  iconColor: theme.brandPrimary,
                  title: list.name,
                  countLabel: '${list.count} 字',
                  onTap: () =>
                      context.push('/lists/${Uri.encodeComponent(list.id)}'),
                ),
                const SizedBox(width: 10),
              ],
              SquishyTap(
                onTap: () => showCreateWordListDialog(context, ref),
                child: Container(
                  width: 132,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: theme.bgSurface.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.borderSubtle,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      MarshmallowPlusIcon(
                        size: 20,
                        color: theme.textSecondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '建立清單',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ListStripCard extends StatelessWidget {
  const _ListStripCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.countLabel,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String countLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      child: Container(
        width: 142,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.bgSurface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Icon(icon, size: 18, color: iconColor),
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
