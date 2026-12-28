import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/star_icon.dart';

/// Interactive 5-step tutorial mode.
/// Uses a sandbox flashcard (`imply`) that mirrors the real App interactions
/// without ever modifying real FSRS progress, word lists, or daily review counts.
class TutorialScreen extends ConsumerStatefulWidget {
  const TutorialScreen({super.key});

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen> {
  static const int _totalSteps = 5;
  static const double _cardHeight = 330;

  final PageController _pageController = PageController();
  int _step = 0;

  // Step 1 sandbox swipe state
  double _dragDx = 0;
  double _flyOutTarget = 0;
  bool _isFlyingOut = false;
  String? _swipeFeedback;

  // Step 2 sandbox 3D flip state
  bool _step2Flipped = false;
  bool _step2ShowHint = false;

  // Step 3 sandbox mini-lists state (reorder + toggle `imply`)
  final List<({String id, String name, bool hasWord, int baseCount})>
      _miniLists = <({String id, String name, bool hasWord, int baseCount})>[
    (id: 'exam', name: '段考範圍', hasWord: true, baseCount: 11),
    (id: 'writing', name: '寫作高頻', hasWord: false, baseCount: 6),
  ];
  String? _miniHoverId;

  // Step 4 sandbox Chinese-front + 3D flip state
  bool _step4ChineseFront = true;
  bool _step4Flipped = false;
  int _step4HintLevel = 0;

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

  void _speakSample() {
    HapticFeedback.selectionClick();
    try {
      ref.read(pronunciationServiceProvider).speakText('imply');
    } catch (_) {
      // Safe fallback in headless tests / unsupported browsers.
    }
  }

  Future<void> _simulateSwipe({required bool known}) async {
    if (_isFlyingOut) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isFlyingOut = true;
      _flyOutTarget = known ? 380 : -380;
      _swipeFeedback = known ? '已標記：學會（範例）' : '已標記：再複習（範例）';
    });
    await Future<void>.delayed(const Duration(milliseconds: 230));
    if (!mounted) return;
    setState(() {
      _dragDx = 0;
      _flyOutTarget = 0;
      _isFlyingOut = false;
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
                      _StepScrollFrame(child: _buildStep1Swipe(theme)),
                      _StepScrollFrame(child: _buildStep2FlipAndRoot(theme)),
                      _StepScrollFrame(child: _buildStep3Lists(theme)),
                      _StepScrollFrame(child: _buildStep4ChineseFront(theme)),
                      _StepScrollFrame(child: _buildStep5Ready(theme)),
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

  Widget _buildLevelBadge(MarshmallowTheme theme, int level) {
    final palette = theme.levelPalette(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
      ),
      child: Text(
        'Lv.$level',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: palette.text,
        ),
      ),
    );
  }

  Widget _buildAudioCircleButton(MarshmallowTheme theme) {
    return Semantics(
      button: true,
      label: '播放示範發音',
      child: SquishyTap(
        pressedScale: 0.90,
        onTap: _speakSample,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: theme.bgSurfaceSecondary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: MarshmallowVolumeIcon(
            size: 16,
            color: theme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildStep1Swipe(MarshmallowTheme theme) {
    final activeDx = _isFlyingOut ? _flyOutTarget : _dragDx;
    final ratio = (activeDx / 120).clamp(-1.0, 1.0);
    final isKnownSide = ratio > 0.14;
    final isUnknownSide = ratio < -0.14;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '滑卡記憶',
            subtitle: '左右滑動示範字卡',
          ),
          const Spacer(),
          // Stacked card depth shadow hint like real review deck
          Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Transform.translate(
                offset: const Offset(0, 10),
                child: Transform.scale(
                  scale: 0.94,
                  child: Container(
                    height: _cardHeight,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.bgSurfaceSecondary.withValues(alpha: 0.6),
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.flashcard),
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onHorizontalDragUpdate: (d) {
                  if (_isFlyingOut) return;
                  setState(() {
                    _dragDx = (_dragDx + d.delta.dx).clamp(-160.0, 160.0);
                  });
                },
                onHorizontalDragEnd: (_) {
                  if (_isFlyingOut) return;
                  if (_dragDx > 68) {
                    _simulateSwipe(known: true);
                  } else if (_dragDx < -68) {
                    _simulateSwipe(known: false);
                  } else {
                    setState(() => _dragDx = 0);
                  }
                },
                child: AnimatedContainer(
                  duration: Duration(milliseconds: _isFlyingOut ? 220 : 180),
                  curve: Curves.easeOutCubic,
                  transform: Matrix4.identity()
                    ..translateByDouble(activeDx, activeDx.abs() * 0.04, 0, 1)
                    ..rotateZ(ratio * 0.10),
                  transformAlignment: Alignment.center,
                  height: _cardHeight,
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isKnownSide
                        ? theme.known.bg
                        : (isUnknownSide ? theme.unknown.bg : theme.bgSurface),
                    borderRadius:
                        BorderRadius.circular(MarshmallowRadii.flashcard),
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          _buildLevelBadge(theme, 4),
                          const Spacer(),
                          if (isKnownSide || isUnknownSide)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: (isKnownSide
                                        ? theme.known.text
                                        : theme.unknown.text)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  MarshmallowRadii.pill,
                                ),
                              ),
                              child: Text(
                                isKnownSide ? '學會' : '再複習',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isKnownSide
                                      ? theme.known.text
                                      : theme.unknown.text,
                                ),
                              ),
                            )
                          else
                            _buildAudioCircleButton(theme),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        'imply',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'im · ply',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: theme.brandSoftText,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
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
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SquishyTap(
                onTap: () => _simulateSwipe(known: false),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: theme.unknown.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '不會',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: theme.unknown.text,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SquishyTap(
                onTap: () => _simulateSwipe(known: true),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: theme.known.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '學會',
                    style: TextStyle(
                      fontSize: 13.5,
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
    final front = Container(
      height: _cardHeight,
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.bgSurface,
        borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              _buildLevelBadge(theme, 4),
              const Spacer(),
              _buildAudioCircleButton(theme),
            ],
          ),
          const Spacer(),
          Text(
            'imply',
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w800,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '點一下卡片 3D 翻面',
            style: TextStyle(
              fontSize: 12.5,
              color: theme.textTertiary,
            ),
          ),
          const Spacer(),
          SquishyTap(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _step2ShowHint = !_step2ShowHint);
            },
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: _step2ShowHint
                    ? theme.brandSoftBg
                    : theme.bgSurfaceSecondary,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MarshmallowPuzzleIcon(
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
    );

    final back = Container(
      height: _cardHeight,
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.bgSurface,
        borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'imply',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              _buildLevelBadge(theme, 4),
              const Spacer(),
              Text(
                '再點翻回',
                style: TextStyle(
                  fontSize: 11.5,
                  color: theme.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '[v.] 暗示，意味著',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _MorphemeBreakdownCard(
            badge: '字首',
            morpheme: 'im-',
            meaning: '向內、進入',
            bg: theme.prefix.bg,
            fg: theme.prefix.text,
          ),
          const SizedBox(height: 8),
          _MorphemeBreakdownCard(
            badge: '字根',
            morpheme: 'ply',
            meaning: '折疊、包含',
            bg: theme.root.bg,
            fg: theme.root.text,
          ),
          const Spacer(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.bgSurfaceSecondary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Her silence seemed to imply disagreement.',
              style: TextStyle(
                fontSize: 13,
                color: theme.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '翻面與字根',
            subtitle: '體驗真實 3D 翻面與字首字根拆解',
          ),
          const Spacer(),
          _Tutorial3DFlipCard(
            isFlipped: _step2Flipped,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _step2Flipped = !_step2Flipped);
            },
            front: front,
            back: back,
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
            subtitle: '點一下把示範單字加入，長按可拖曳換位置',
          ),
          const Spacer(),
          // Authentic mini Home `我的清單` section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.bgSurfaceSecondary.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(MarshmallowRadii.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      '我的清單',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    MarshmallowUploadIcon(
                      size: 13.5,
                      color: theme.brandSoftText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '匯入',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: theme.brandSoftText,
                      ),
                    ),
                    const SizedBox(width: 10),
                    MarshmallowPlusIcon(
                      size: 13.5,
                      color: theme.brandSoftText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '建立',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: theme.brandSoftText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 84,
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context)
                        .copyWith(scrollbars: false),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: <Widget>[
                        Container(
                          width: 112,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: theme.bgSurface,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              MarshmallowStarIcon(
                                filled: false,
                                size: 17,
                                color: theme.star.accent,
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    '收藏單字',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '18 字',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        for (var i = 0; i < _miniLists.length; i++) ...<Widget>[
                          DragTarget<String>(
                            onWillAcceptWithDetails: (d) {
                              final ok = d.data != _miniLists[i].id;
                              if (ok && _miniHoverId != _miniLists[i].id) {
                                setState(
                                    () => _miniHoverId = _miniLists[i].id);
                              }
                              return ok;
                            },
                            onLeave: (_) {
                              if (_miniHoverId == _miniLists[i].id) {
                                setState(() => _miniHoverId = null);
                              }
                            },
                            onAcceptWithDetails: (d) {
                              final fromIdx = _miniLists
                                  .indexWhere((x) => x.id == d.data);
                              if (fromIdx >= 0 && fromIdx != i) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  final moved = _miniLists.removeAt(fromIdx);
                                  _miniLists.insert(i, moved);
                                  _miniHoverId = null;
                                });
                              }
                            },
                            builder: (context, candidate, _) {
                              final item = _miniLists[i];
                              final count =
                                  item.baseCount + (item.hasWord ? 1 : 0);
                              final card = SquishyTap(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _miniLists[i] = (
                                      id: item.id,
                                      name: item.name,
                                      hasWord: !item.hasWord,
                                      baseCount: item.baseCount,
                                    );
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 122,
                                  height: 84,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (_miniHoverId == item.id &&
                                            candidate.isNotEmpty)
                                        ? theme.brandSoftBg
                                        : theme.bgSurface,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          MarshmallowBookmarkIcon(
                                            filled: item.hasWord,
                                            size: 17,
                                            color: theme.brandPrimary,
                                          ),
                                          const Spacer(),
                                          if (item.hasWord)
                                            Text(
                                              '已收錄',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: theme.brandSoftText,
                                              ),
                                            ),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            item.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: theme.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            '$count 字',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: theme.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              return LongPressDraggable<String>(
                                data: item.id,
                                delay: const Duration(milliseconds: 220),
                                onDragStarted: HapticFeedback.mediumImpact,
                                feedback: Material(
                                  color: Colors.transparent,
                                  child: Transform.scale(
                                    scale: 1.05,
                                    child: Opacity(opacity: 0.94, child: card),
                                  ),
                                ),
                                childWhenDragging:
                                    Opacity(opacity: 0.30, child: card),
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
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: theme.bgSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      Text(
                        'imply',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildLevelBadge(theme, 4),
                      const Spacer(),
                      Text(
                        '點上方卡片收錄',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              MarshmallowSparklesIcon(size: 14, color: theme.brandSoftText),
              const SizedBox(width: 5),
              Text(
                '支援貼文章抓字與分享碼互傳',
                style: TextStyle(
                  fontSize: 12.5,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  String _progressiveHintText() {
    if (_step4HintLevel == 1) return 'i _ _ _ y（5 字母）';
    if (_step4HintLevel >= 2) return 'i m _ _ y（5 字母）';
    return '';
  }

  Widget _buildStep4ChineseFront(MarshmallowTheme theme) {
    final frontFace = Container(
      height: _cardHeight,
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
              _buildLevelBadge(theme, 4),
              SquishyTap(
                pressedScale: 0.90,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _step4ChineseFront = !_step4ChineseFront;
                    _step4HintLevel = 0;
                    _step4Flipped = false;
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
              fontSize: _step4ChineseFront ? 24 : 38,
              fontWeight: FontWeight.w800,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '點卡片翻面看答案',
            style: TextStyle(
              fontSize: 12,
              color: theme.textTertiary,
            ),
          ),
          const Spacer(),
          if (_step4ChineseFront && _step4HintLevel > 0) ...<Widget>[
            Text(
              _progressiveHintText(),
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
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _step4HintLevel = (_step4HintLevel + 1) % 3;
                  });
                },
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _step4HintLevel > 0
                        ? theme.brandSoftBg
                        : theme.bgSurfaceSecondary,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MarshmallowLightbulbIcon(
                        size: 14,
                        color: _step4HintLevel > 0
                            ? theme.brandSoftText
                            : theme.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _step4HintLevel == 0
                            ? '提示'
                            : (_step4HintLevel == 1 ? '再提示' : '隱藏'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _step4HintLevel > 0
                              ? theme.brandSoftText
                              : theme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SquishyTap(
                onTap: _speakSample,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: theme.bgSurfaceSecondary,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MarshmallowVolumeIcon(
                        size: 14,
                        color: theme.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '發音',
                        style: TextStyle(
                          fontSize: 12,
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
        ],
      ),
    );

    final backFace = Container(
      height: _cardHeight,
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.bgSurface,
        borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              _buildLevelBadge(theme, 4),
              const Spacer(),
              Text(
                '再點翻回',
                style: TextStyle(
                  fontSize: 11.5,
                  color: theme.textTertiary,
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
          const SizedBox(height: 6),
          Text(
            '[ɪmˋplaɪ]',
            style: TextStyle(
              fontSize: 14,
              color: theme.textTertiary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '[v.] 暗示，意味著',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.textSecondary,
            ),
          ),
          const Spacer(),
          SquishyTap(
            onTap: _speakSample,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: theme.brandSoftBg,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MarshmallowVolumeIcon(
                    size: 14,
                    color: theme.brandSoftText,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '發音',
                    style: TextStyle(
                      fontSize: 12,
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
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: <Widget>[
          _buildStepHeader(
            theme,
            title: '中文封面',
            subtitle: '切換中／英封面，提示兩段漸進揭露',
          ),
          const Spacer(),
          _Tutorial3DFlipCard(
            isFlipped: _step4Flipped,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _step4Flipped = !_step4Flipped);
            },
            front: frontFace,
            back: backFace,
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
            subtitle: '隨時都能在「設定 → 使用教學」重看',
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
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: theme.brandSoftText,
                    thumbColor: theme.brandSoftText,
                    inactiveTrackColor: theme.bgSurfaceSecondary,
                  ),
                  child: Slider(
                    value: math.min(math.max(dailyGoal.toDouble(), 10), 60),
                    min: 10,
                    max: 60,
                    divisions: 10,
                    onChanged: (v) =>
                        ref.read(appSettingsProvider.notifier).setDailyGoal(
                              v.round(),
                            ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '6,160 個學測詞彙已就緒，支援離線滑卡與智慧間隔複習。',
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

/// Real 3D flip card matching `SwipeReviewScreen._FlippableFlashcard`.
class _Tutorial3DFlipCard extends StatefulWidget {
  const _Tutorial3DFlipCard({
    required this.isFlipped,
    required this.onTap,
    required this.front,
    required this.back,
  });

  final bool isFlipped;
  final VoidCallback onTap;
  final Widget front;
  final Widget back;

  @override
  State<_Tutorial3DFlipCard> createState() => _Tutorial3DFlipCardState();
}

class _Tutorial3DFlipCardState extends State<_Tutorial3DFlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    value: widget.isFlipped ? 1.0 : 0.0,
  );
  late final Animation<double> _anim = CurvedAnimation(
    parent: _controller,
    curve: const Cubic(0.22, 1.0, 0.36, 1.0),
  );

  @override
  void didUpdateWidget(covariant _Tutorial3DFlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFlipped != widget.isFlipped) {
      if (widget.isFlipped) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frontLayer = RepaintBoundary(child: widget.front);
    final backLayer = RepaintBoundary(
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..rotateY(math.pi),
        child: widget.back,
      ),
    );

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final v = _anim.value;
          final angle = v * math.pi;
          final showBack = angle > math.pi / 2;
          final liftScale = 1.0 + 0.025 * math.sin(v * math.pi);

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..scaleByDouble(liftScale, liftScale, 1.0, 1.0)
              ..rotateY(angle),
            child: IndexedStack(
              index: showBack ? 1 : 0,
              sizing: StackFit.loose,
              children: <Widget>[frontLayer, backLayer],
            ),
          );
        },
      ),
    );
  }
}

class _StepScrollFrame extends StatelessWidget {
  const _StepScrollFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(child: child),
          ),
        );
      },
    );
  }
}

class _MorphemeBreakdownCard extends StatelessWidget {
  const _MorphemeBreakdownCard({
    required this.badge,
    required this.morpheme,
    required this.meaning,
    required this.bg,
    required this.fg,
  });

  final String badge;
  final String morpheme;
  final String meaning;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Text(
            badge,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            morpheme,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
          const Spacer(),
          Text(
            meaning,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: fg.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
