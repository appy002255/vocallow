import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/squishy_tap.dart';

/// Interactive 5-step tutorial mode.
/// Uses a sandbox flashcard (`imply`) that never modifies real FSRS progress,
/// word lists, or daily review counts.
class TutorialScreen extends ConsumerStatefulWidget {
  const TutorialScreen({super.key});

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen> {
  static const int _totalSteps = 5;

  final PageController _pageController = PageController();
  int _step = 0;

  // Sandbox state (never touches VocabStore or WordLists)
  double _dragDx = 0;
  String? _swipeFeedback;
  bool _step2Flipped = false;
  bool _step2ShowHint = false;
  bool _step4ChineseFront = true;
  bool _step4ShowHint = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish({bool goHome = true}) {
    ref.read(appSettingsProvider.notifier).markTutorialCompleted();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else if (goHome) {
        router.go('/home');
      }
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _goToStep(int next) {
    final target = next.clamp(0, _totalSteps - 1);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _simulateSwipe({required bool known}) {
    HapticFeedback.selectionClick();
    setState(() {
      _dragDx = 0;
      _swipeFeedback = known ? '已標記：學會（範例）' : '已標記：再複習（範例）';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final isLast = _step == _totalSteps - 1;

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: <Widget>[
                // Top Bar: Step Dots + Skip
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
                  child: Row(
                    children: <Widget>[
                      Row(
                        children: List<Widget>.generate(_totalSteps, (i) {
                          final active = i == _step;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.only(right: 6),
                            width: active ? 22 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active
                                  ? theme.brandSoftText
                                  : theme.bgSurfaceSecondary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        }),
                      ),
                      const Spacer(),
                      SquishyTap(
                        onTap: () => _finish(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            '略過',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: theme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Step Pages
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (idx) => setState(() => _step = idx),
                    children: <Widget>[
                      _buildStep1Swipe(theme),
                      _buildStep2FlipAndRoot(theme),
                      _buildStep3Lists(theme),
                      _buildStep4ChineseFront(theme),
                      _buildStep5Ready(theme),
                    ],
                  ),
                ),

                // Bottom Navigation Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Row(
                    children: <Widget>[
                      if (_step > 0)
                        SquishyTap(
                          onTap: () => _goToStep(_step - 1),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                            child: Text(
                              '上一步',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.textSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 64),
                      const Spacer(),
                      SquishyTap(
                        pressedScale: 0.96,
                        onTap: isLast
                            ? () => _finish()
                            : () => _goToStep(_step + 1),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          decoration: BoxDecoration(
                            color: theme.brandSoftBg,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.pill),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            isLast ? '開始使用' : '下一步',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: theme.brandSoftText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepHeader(
    MarshmallowTheme theme, {
    required String title,
    required String subtitle,
  }) {
    return Column(
      children: <Widget>[
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: theme.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: theme.textSecondary,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildStep1Swipe(MarshmallowTheme theme) {
    final ratio = (_dragDx / 110).clamp(-1.0, 1.0);
    final isKnownSide = ratio > 0.15;
    final isUnknownSide = ratio < -0.15;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '滑卡記憶',
            subtitle: '試著左右滑動這張示範字卡（不會影響真實進度）',
          ),
          const Spacer(),
          GestureDetector(
            onHorizontalDragUpdate: (d) {
              setState(() {
                _dragDx = (_dragDx + d.delta.dx).clamp(-140.0, 140.0);
              });
            },
            onHorizontalDragEnd: (_) {
              if (_dragDx > 65) {
                _simulateSwipe(known: true);
              } else if (_dragDx < -65) {
                _simulateSwipe(known: false);
              } else {
                setState(() => _dragDx = 0);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              transform: Matrix4.identity()
                ..translateByDouble(_dragDx, 0, 0, 1)
                ..rotateZ(ratio * 0.08),
              transformAlignment: Alignment.center,
              height: 290,
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isKnownSide
                    ? theme.known.bg
                    : (isUnknownSide ? theme.unknown.bg : theme.bgSurface),
                borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.levelPalette(4).bg,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Text(
                          'Lv.4',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.levelPalette(4).text,
                          ),
                        ),
                      ),
                      if (isKnownSide || isUnknownSide)
                        Text(
                          isKnownSide ? '學會' : '再複習',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isKnownSide
                                ? theme.known.text
                                : theme.unknown.text,
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'imply',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'v.  [ɪmˋplaɪ]',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '← 左滑：不會　　右滑：學會 →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SquishyTap(
                onTap: () => _simulateSwipe(known: false),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: theme.unknown.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '不會',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: theme.unknown.text,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SquishyTap(
                onTap: () => _simulateSwipe(known: true),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: theme.known.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '學會',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: theme.known.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 20,
            child: _swipeFeedback != null
                ? Text(
                    _swipeFeedback!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: theme.brandSoftText,
                    ),
                  )
                : null,
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildStep2FlipAndRoot(MarshmallowTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '翻面與字根',
            subtitle: '點字卡翻面看釋義與字首字根拆解',
          ),
          const Spacer(),
          SquishyTap(
            pressedScale: 0.98,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _step2Flipped = !_step2Flipped);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 310,
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.bgSurface,
                borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
              ),
              child: _step2Flipped
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'imply',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              '再點翻回',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: theme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            _MorphemeMiniTag(
                              text: 'im- 向內',
                              bg: theme.prefix.bg,
                              fg: theme.prefix.text,
                            ),
                            _MorphemeMiniTag(
                              text: 'ply 折疊',
                              bg: theme.root.bg,
                              fg: theme.root.text,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '[v.] 暗示，意味著',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.bgSurfaceSecondary,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Her silence seemed to imply disagreement.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: theme.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: <Widget>[
                        const Spacer(),
                        Text(
                          'imply',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '點一下卡片翻面',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: theme.textTertiary,
                          ),
                        ),
                        const Spacer(),
                        SquishyTap(
                          onTap: () =>
                              setState(() => _step2ShowHint = !_step2ShowHint),
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: _step2ShowHint
                                  ? theme.brandSoftBg
                                  : theme.bgSurfaceSecondary,
                              borderRadius:
                                  BorderRadius.circular(MarshmallowRadii.pill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  LucideIcons.puzzle,
                                  size: 14,
                                  color: _step2ShowHint
                                      ? theme.brandSoftText
                                      : theme.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _step2ShowHint ? 'im- + ply' : '提示',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _step2ShowHint
                                        ? theme.brandSoftText
                                        : theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildStep3Lists(MarshmallowTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '我的清單',
            subtitle: '整理小考範圍、貼文章抓字，也能傳分享碼',
          ),
          const Spacer(),
          Container(
            decoration: BoxDecoration(
              color: theme.bgSurface,
              borderRadius: BorderRadius.circular(MarshmallowRadii.card),
            ),
            child: Column(
              children: <Widget>[
                _InfoRow(
                  icon: MarshmallowBookmarkIcon(
                    filled: true,
                    size: 18,
                    color: theme.brandSoftText,
                  ),
                  iconColor: theme.brandSoftText,
                  title: '建立專屬清單',
                  subtitle: '不影響官方 6,160 詞統計',
                ),
                Divider(
                  height: 1,
                  indent: 18,
                  endIndent: 18,
                  color: theme.borderSubtle.withValues(alpha: 0.45),
                ),
                _InfoRow(
                  icon: Icon(
                    LucideIcons.sparkles,
                    size: 18,
                    color: theme.brandSoftText,
                  ),
                  iconColor: theme.brandSoftText,
                  title: '文章抓字匯入',
                  subtitle: '預設自動篩出 Lv.3–6 單字',
                ),
                Divider(
                  height: 1,
                  indent: 18,
                  endIndent: 18,
                  color: theme.borderSubtle.withValues(alpha: 0.45),
                ),
                _InfoRow(
                  icon: Icon(
                    LucideIcons.share2,
                    size: 18,
                    color: theme.brandSoftText,
                  ),
                  iconColor: theme.brandSoftText,
                  title: '分享碼互傳',
                  subtitle: '僅傳單字，不含個人進度',
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildStep4ChineseFront(MarshmallowTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '中文封面',
            subtitle: '點右側圓鈕一鍵切換中翻英／英翻中',
          ),
          const Spacer(),
          Container(
            height: 290,
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.bgSurface,
              borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
            ),
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.levelPalette(4).bg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      child: Text(
                        'Lv.4',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.levelPalette(4).text,
                        ),
                      ),
                    ),
                    SquishyTap(
                      pressedScale: 0.90,
                      onTap: () {
                        setState(() {
                          _step4ChineseFront = !_step4ChineseFront;
                          _step4ShowHint = false;
                        });
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _step4ChineseFront
                              ? theme.brandSoftBg
                              : theme.bgSurfaceSecondary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _step4ChineseFront ? '中' : '英',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _step4ChineseFront
                                ? theme.brandSoftText
                                : theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  _step4ChineseFront ? '[v.] 暗示，意味著' : 'imply',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: _step4ChineseFront ? 24 : 36,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const Spacer(),
                if (_step4ChineseFront && _step4ShowHint) ...<Widget>[
                  Text(
                    'i _ _ _ y（5 字母）',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: theme.brandSoftText,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    SquishyTap(
                      onTap: () =>
                          setState(() => _step4ShowHint = !_step4ShowHint),
                      child: Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: _step4ShowHint
                              ? theme.brandSoftBg
                              : theme.bgSurfaceSecondary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              LucideIcons.lightbulb,
                              size: 14,
                              color: _step4ShowHint
                                  ? theme.brandSoftText
                                  : theme.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '提示',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _step4ShowHint
                                    ? theme.brandSoftText
                                    : theme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: theme.bgSurfaceSecondary,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            LucideIcons.volume2,
                            size: 14,
                            color: theme.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '發音',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildStep5Ready(MarshmallowTheme theme) {
    final dailyGoal = ref.watch(appSettingsProvider.select((s) => s.dailyGoal));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '準備好了',
            subtitle: '之後隨時都能在「設定 → 使用教學」重看',
          ),
          const Spacer(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: theme.bgSurface,
              borderRadius: BorderRadius.circular(MarshmallowRadii.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '每日目標字數',
                      style: TextStyle(
                        fontSize: 14.5,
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
                        color: theme.brandSoftBg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                      child: Text(
                        '$dailyGoal 字/日',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: theme.brandSoftText,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: math.min(math.max(dailyGoal.toDouble(), 10), 60),
                  min: 10,
                  max: 60,
                  divisions: 10,
                  onChanged: (v) =>
                      ref.read(appSettingsProvider.notifier).setDailyGoal(
                            v.round(),
                          ),
                ),
                const SizedBox(height: 6),
                Text(
                  '6,160 個學測詞彙已準備就緒，支援離線滑卡與智慧間隔複習。',
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _MorphemeMiniTag extends StatelessWidget {
  const _MorphemeMiniTag({
    required this.text,
    required this.bg,
    required this.fg,
  });

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final Widget icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      child: Row(
        children: <Widget>[
          IconTheme(
            data: IconThemeData(color: iconColor, size: 18),
            child: icon,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: theme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
