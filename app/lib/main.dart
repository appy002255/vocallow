import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router/app_router.dart';
import 'state/app_providers.dart';
import 'theme/marshmallow_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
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

    return MaterialApp.router(
      title: 'GXTRO Vocallow',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _MarshmallowScrollBehavior(),
      themeMode: themeMode,
      theme: MarshmallowTheme.buildThemeData(MarshmallowTheme.light),
      darkTheme: MarshmallowTheme.buildThemeData(MarshmallowTheme.dark),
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
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 780) {
              return child;
            }
            final theme = context.marshmallow;
            final outerBg = theme.isDark
                ? const Color(0xFF130F0E)
                : const Color(0xFFF3ECE4);
            return ColoredBox(
              color: outerBg,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.bgCanvas,
                      border: Border.symmetric(
                        vertical: BorderSide(color: theme.borderSubtle),
                      ),
                      boxShadow: theme.navFloatShadow,
                    ),
                    child: ClipRect(child: child),
                  ),
                ),
              ),
            );
          },
        );
      },
      routerConfig: router,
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
