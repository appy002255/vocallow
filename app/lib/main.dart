import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/models/vocab_models.dart';
import 'router/app_router.dart';
import 'state/app_providers.dart';
import 'theme/marshmallow_theme.dart';
import 'utils/web_theme_sync.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  runApp(
    const ProviderScope(
      child: VocallowApp(),
    ),
  );
}

class VocallowApp extends ConsumerWidget {
  const VocallowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(
      appSettingsProvider.select((s) => s.materialThemeMode),
    );
    final themePref = ref.watch(
      appSettingsProvider.select((s) => s.themePreference),
    );
    final lightPalette = themePref == VocallowThemePreference.studioLight
        ? MarshmallowTheme.studioLight
        : MarshmallowTheme.light;
    final darkPalette = themePref == VocallowThemePreference.studioDark
        ? MarshmallowTheme.studioDark
        : MarshmallowTheme.dark;

    return MaterialApp.router(
      title: 'GXTRO Vocallow',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _MarshmallowScrollBehavior(),
      themeMode: themeMode,
      theme: MarshmallowTheme.buildThemeData(lightPalette),
      darkTheme: MarshmallowTheme.buildThemeData(darkPalette),
      themeAnimationDuration: const Duration(milliseconds: 240),
      themeAnimationCurve: Curves.easeOutCubic,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const <Locale>[
        Locale('zh', 'TW'),
        Locale('en', 'US'),
      ],
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        final theme = context.marshmallow;
        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              theme.isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness:
              theme.isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarIconBrightness:
              theme.isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        );

        if (kIsWeb) {
          final hex =
              '#${theme.bgCanvas.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
          syncWebThemeColor(hex);
        }

        final layeredChild = theme.isGlass
            ? Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  StudioBrushedBackdrop(isDark: theme.isDark),
                  child,
                  StudioQuadroFrame(isDark: theme.isDark),
                ],
              )
            : child;

        final responsiveChild = LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 780) {
              return layeredChild;
            }
            final outerBg = theme.isGlass
                ? (theme.isDark
                    ? const Color(0xFF101112)
                    : const Color(0xFFC5C6C5))
                : (theme.isDark
                    ? const Color(0xFF130F0E)
                    : const Color(0xFFF3ECE4));
            return ColoredBox(
              color: outerBg,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          theme.isGlass ? Colors.transparent : theme.bgCanvas,
                      border: Border.symmetric(
                        vertical: BorderSide(color: theme.borderSubtle),
                      ),
                      boxShadow: theme.navFloatShadow,
                    ),
                    child: ClipRect(child: layeredChild),
                  ),
                ),
              ),
            );
          },
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: kIsWeb
              ? responsiveChild
              : _NativeWatercolorSplashGate(child: responsiveChild),
        );
      },
      routerConfig: router,
    );
  }
}

/// Seamless watercolor paper splash screen for native Android/Desktop builds.
/// Automatically skipped in widget tests to keep tests fast and deterministic.
class _NativeWatercolorSplashGate extends ConsumerStatefulWidget {
  const _NativeWatercolorSplashGate({required this.child});

  final Widget child;

  @override
  ConsumerState<_NativeWatercolorSplashGate> createState() =>
      _NativeWatercolorSplashGateState();
}

class _NativeWatercolorSplashGateState
    extends ConsumerState<_NativeWatercolorSplashGate>
    with SingleTickerProviderStateMixin {
  static const Color _paperColor = Color(0xFFF6F2E7);

  bool _visible = true;
  bool _fadingOut = false;
  bool _minTimeElapsed = false;
  Timer? _minTimer;
  Timer? _removeTimer;
  late final AnimationController _dotsController;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (_isWidgetTest) {
      _visible = false;
      return;
    }
    _dotsController.repeat();
    _minTimer = Timer(const Duration(milliseconds: 700), () {
      _minTimeElapsed = true;
      _tryDismiss();
    });
  }

  void _tryDismiss({bool force = false}) {
    if (!mounted || !_visible || _fadingOut) return;
    if (!force) {
      if (!_minTimeElapsed) return;
      final store = ref.read(vocabStoreProvider);
      if (store.words.isEmpty) return;
    }
    setState(() => _fadingOut = true);
    _removeTimer = Timer(const Duration(milliseconds: 440), () {
      if (mounted) {
        _dotsController.stop();
        setState(() => _visible = false);
      }
    });
  }

  @override
  void dispose() {
    _minTimer?.cancel();
    _removeTimer?.cancel();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return widget.child;

    final hasWords = ref.watch(
      vocabStoreProvider.select((s) => s.words.isNotEmpty),
    );
    if (hasWords && _minTimeElapsed && !_fadingOut) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryDismiss());
    }

    return Stack(
      children: <Widget>[
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _fadingOut,
            child: AnimatedOpacity(
              opacity: _fadingOut ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              child: ColoredBox(
                color: _paperColor,
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 480,
                              maxHeight: 640,
                            ),
                            child: Image.asset(
                              'assets/images/splash_card.webp',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 32),
                        child: AnimatedBuilder(
                          animation: _dotsController,
                          builder: (context, _) {
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List<Widget>.generate(3, (index) {
                                final phase =
                                    (_dotsController.value - index * 0.16) %
                                        1.0;
                                final pulse = phase < 0.4
                                    ? (phase / 0.4)
                                    : (phase < 0.8
                                        ? 1.0 - ((phase - 0.4) / 0.4)
                                        : 0.0);
                                return Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF9E8FA8).withValues(
                                      alpha: 0.25 + pulse * 0.60,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MarshmallowScrollBehavior extends MaterialScrollBehavior {
  const _MarshmallowScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
      };
}
