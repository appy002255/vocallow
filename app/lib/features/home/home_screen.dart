import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/pwa_install_banner.dart';
import '../../widgets/squishy_tap.dart';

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
      backgroundColor: theme.bgCanvas,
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
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.textTertiary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _greetingByHour(),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                // Streak Pill (Buttercream)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: theme.star.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    border: Border.all(
                      color: theme.star.surface.withValues(alpha: 0.7),
                    ),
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
              ],
            ),

            const SizedBox(height: 16),

            // Web-only dismissible PWA Install Guide Banner (auto-hidden when installed)
            const PwaInstallBanner(),

            // Hero Daily Goal Card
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '今日目標進度',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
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
                        child: Text(
                          '$todayDone / $dailyGoal 字',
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
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: theme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '依 FSRS 智慧間隔排程，優先複習快遺忘的學測核心字。',
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Daily Mix Level Selector (Lv.1 - Lv.6 multi-select)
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
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.bg
                                      : theme.bgSurfaceSecondary,
                                  borderRadius: BorderRadius.circular(
                                    MarshmallowRadii.pill,
                                  ),
                                  border: Border.all(
                                    color: selected
                                        ? palette.text.withValues(alpha: 0.45)
                                        : theme.borderSubtle,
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

            const SizedBox(height: 24),

            // Quick Review Bento Row
            Text(
              '快速複習入口',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _BentoShortcutCard(
                    icon: LucideIcons.star,
                    title: '重點單字',
                    subtitle: '${store.totalStarredCount} 字待複習',
                    bgColor: theme.star.bg,
                    borderColor: theme.star.surface.withValues(alpha: 0.6),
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
                    bgColor: theme.unknown.bg,
                    borderColor: theme.unknown.surface.withValues(alpha: 0.6),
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
            // Random Quiz Entry Card (10-Year GSAT Past Exams + Level Vocab Quiz)
            SquishyTap(
              pressedScale: 0.97,
              onTap: () => context.push('/quiz'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: theme.brandSoftBg,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.card),
                  border: Border.all(
                    color: theme.brandPrimary.withValues(alpha: 0.22),
                  ),
                  boxShadow: theme.cardShadow,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.bgSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        LucideIcons.fileCheck2,
                        size: 20,
                        color: theme.brandSoftText,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '隨機考題測驗',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: theme.brandSoftText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '106–115 歷屆學測真題 · 指定級數四選一刷題',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.brandSoftText.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: theme.brandSoftText,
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
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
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
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.borderColor,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color bgColor;
  final Color borderColor;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(MarshmallowRadii.card),
          border: Border.all(color: borderColor),
          boxShadow: theme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: theme.bgSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: theme.isDark ? theme.rimHighlightColor : theme.borderSubtle,
          ),
          boxShadow: theme.cardShadow,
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
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              strokeWidth: strokeWidth,
              strokeCap: StrokeCap.round,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          Text(
            centerText,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: centerTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
