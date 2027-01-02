import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/models/vocab_models.dart';
import '../features/home/home_screen.dart';
import '../features/library/library_screen.dart';
import '../features/lists/word_list_detail_screen.dart';
import '../features/morpheme/morpheme_detail_screen.dart';
import '../features/quiz/random_quiz_screen.dart';
import '../features/review/swipe_review_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tutorial/tutorial_screen.dart';
import '../features/word/word_detail_screen.dart';
import '../theme/marshmallow_theme.dart';
import '../widgets/squishy_tap.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    routes: <RouteBase>[
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return _VocallowShellScaffold(
            location: state.uri.path,
            child: child,
          );
        },
        routes: <RouteBase>[
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => _softTabPage(
              key: state.pageKey,
              child: HomeScreen(
                initialImportCode: state.uri.queryParameters['import'],
              ),
            ),
          ),
          GoRoute(
            path: '/library',
            pageBuilder: (context, state) {
              final tab = state.uri.queryParameters['tab'];
              final level =
                  int.tryParse(state.uri.queryParameters['level'] ?? '');
              final status = state.uri.queryParameters['status'];
              return _softTabPage(
                key: state.pageKey,
                child: LibraryScreen(
                  initialSegment: tab,
                  initialLevel: level,
                  initialStatusFilter: status,
                ),
              );
            },
          ),
          GoRoute(
            path: '/quiz',
            pageBuilder: (context, state) => _softTabPage(
              key: state.pageKey,
              child: const RandomQuizScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => _softTabPage(
              key: state.pageKey,
              child: const SettingsScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/review',
        pageBuilder: (context, state) {
          final request = state.extra as ReviewDeckRequest?;
          return _iosSlidePage(
            key: state.pageKey,
            child: SwipeReviewScreen(request: request),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/morpheme/:key',
        pageBuilder: (context, state) {
          final key = Uri.decodeComponent(state.pathParameters['key'] ?? '');
          return _iosSlidePage(
            key: state.pageKey,
            child: MorphemeDetailScreen(morphemeKey: key),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/tutorial',
        pageBuilder: (context, state) => _iosSlidePage(
          key: state.pageKey,
          child: const TutorialScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/lists/:id',
        pageBuilder: (context, state) {
          final id = Uri.decodeComponent(state.pathParameters['id'] ?? '');
          return _iosSlidePage(
            key: state.pageKey,
            child: WordListDetailScreen(listId: id),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/word/:key',
        pageBuilder: (context, state) {
          final key = Uri.decodeComponent(state.pathParameters['key'] ?? '');
          final crumbs = (state.extra as List<String>?) ?? const <String>[];
          return _iosSlidePage(
            key: state.pageKey,
            child: WordDetailScreen(
              wordKey: key,
              breadcrumbs: crumbs,
            ),
          );
        },
      ),
    ],
  );
});

class _VocallowShellScaffold extends StatelessWidget {
  const _VocallowShellScaffold({
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  int get _currentIndex {
    if (location.startsWith('/library')) return 1;
    if (location.startsWith('/quiz')) return 2;
    if (location.startsWith('/settings')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final h = constraints.maxHeight;
                if (h <= 120 + bottomInset) return child;
                final fadeStart =
                    ((h - (88 + bottomInset)) / h).clamp(0.0, 1.0);
                final fadeEnd =
                    ((h - (72 + bottomInset)) / h).clamp(0.0, 1.0);
                return ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const <Color>[
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                      Colors.transparent,
                    ],
                    stops: <double>[0.0, fadeStart, fadeEnd, 1.0],
                  ).createShader(rect),
                  child: child,
                );
              },
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 14 + bottomInset,
            child: Center(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragEnd: (details) {
                  final vx = details.primaryVelocity ?? 0;
                  if (vx < -220) {
                    if (_currentIndex == 0) context.go('/library');
                    if (_currentIndex == 1) context.go('/quiz');
                    if (_currentIndex == 2) context.go('/settings');
                  } else if (vx > 220) {
                    if (_currentIndex == 3) context.go('/quiz');
                    if (_currentIndex == 2) context.go('/library');
                    if (_currentIndex == 1) context.go('/home');
                  }
                },
                child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    boxShadow: theme.navFloatShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    child: kIsWeb
                        ? Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: theme.isGlass
                                  ? (theme.isDark
                                      ? const Color.fromRGBO(34, 35, 37, 0.90)
                                      : const Color.fromRGBO(
                                          252, 252, 252, 0.90))
                                  : theme.bgSurfaceElevated
                                      .withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(
                                MarshmallowRadii.pill,
                              ),
                              border: Border.all(color: theme.borderSubtle),
                            ),
                            child: _buildNavSegmented(context, theme),
                          )
                        : BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: theme.isGlass
                                    ? (theme.isDark
                                        ? const Color.fromRGBO(38, 39, 41, 0.72)
                                        : const Color.fromRGBO(
                                            255, 255, 255, 0.72))
                                    : theme.bgSurfaceElevated
                                        .withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(
                                  MarshmallowRadii.pill,
                                ),
                                border: Border.all(color: theme.borderSubtle),
                              ),
                              child: _buildNavSegmented(context, theme),
                            ),
                          ),
                  ),
                ),
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavSegmented(BuildContext context, MarshmallowTheme theme) {
    return MarshmallowSlidingSegmented<int>(
      height: 44,
      padding: EdgeInsets.zero,
      trackColor: Colors.transparent,
      pillColor: theme.isGlass ? theme.brandPrimary : theme.brandSoftBg,
      activeTextColor:
          theme.isGlass ? theme.brandOnPrimary : theme.brandSoftText,
      inactiveTextColor: theme.textSecondary,
      pillShadow: const <BoxShadow>[],
      fontSize: 13,
      selectedValue: _currentIndex,
      items: const <({int value, String label, IconData? icon})>[
        (value: 0, label: '首頁', icon: LucideIcons.house),
        (
          value: 1,
          label: '單字庫',
          icon: LucideIcons.bookOpen,
        ),
        (
          value: 2,
          label: '考題',
          icon: LucideIcons.fileCheck2,
        ),
        (
          value: 3,
          label: '進度',
          icon: LucideIcons.slidersHorizontal,
        ),
      ],
      onSelected: (index) {
        if (index == 0) context.go('/home');
        if (index == 1) context.go('/library');
        if (index == 2) context.go('/quiz');
        if (index == 3) context.go('/settings');
      },
    );
  }
}

CustomTransitionPage<void> _softTabPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final theme = context.marshmallow;
      if (theme.isGlass) {
        // Sequential fade-out then fade-in prevents transparent tab ghosting.
        final fadeIn = CurvedAnimation(
          parent: animation,
          curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
        );
        final fadeOut = CurvedAnimation(
          parent: secondaryAnimation,
          curve: const Interval(0.0, 0.35, curve: Curves.easeIn),
        );
        return FadeTransition(
          opacity: ReverseAnimation(fadeOut),
          child: FadeTransition(
            opacity: fadeIn,
            child: child,
          ),
        );
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        reverseCurve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.018),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

CustomTransitionPage<void> _iosSlidePage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduceMotion) {
        return FadeTransition(opacity: animation, child: child);
      }

      // Color Stack bidirectional choreography:
      // 1) Outgoing/underlying page subtly scales down (1.0 -> 0.965) and dims
      //    as a child route pushes above it.
      // 2) Incoming page glides in with a crisp ease-out-expo curve.
      final incoming = CurvedAnimation(
        parent: animation,
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        reverseCurve: Curves.easeOutCubic,
      );
      final outgoing = CurvedAnimation(
        parent: secondaryAnimation,
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        reverseCurve: Curves.easeOutCubic,
      );

      final theme = context.marshmallow;
      final pageChild = (theme.isGlass && animation.status != AnimationStatus.completed)
          ? Stack(
              fit: StackFit.expand,
              children: <Widget>[
                StudioBrushedBackdrop(isDark: theme.isDark),
                child,
              ],
            )
          : child;

      if (kIsWeb) {
        // Avoid full-screen FadeTransition saveLayer passes on mobile WebGL.
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.0, 0),
            end: Offset.zero,
          ).animate(incoming),
          child: pageChild,
        );
      }

      return ScaleTransition(
        scale: Tween<double>(begin: 1.0, end: 0.965).animate(outgoing),
        child: FadeTransition(
          opacity: Tween<double>(begin: 1.0, end: 0.88).animate(outgoing),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(incoming),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(incoming),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.985, end: 1.0).animate(incoming),
                child: pageChild,
              ),
            ),
          ),
        ),
      );
    },
  );
}
