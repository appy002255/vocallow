import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocallow/features/tutorial/tutorial_screen.dart';
import 'package:vocallow/state/app_providers.dart';
import 'package:vocallow/theme/marshmallow_theme.dart';

void main() {
  testWidgets('TutorialScreen steps, sandbox isolation, and completion flag',
      (tester) async {
    final settingsNotifier = AppSettingsNotifier(persist: false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appSettingsProvider.overrideWith((_) => settingsNotifier),
        ],
        child: MaterialApp(
          theme: MarshmallowTheme.buildThemeData(MarshmallowTheme.dark),
          home: const TutorialScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('滑卡記憶'), findsOneWidget);
    expect(find.text('imply'), findsOneWidget);
    expect(settingsNotifier.state.hasCompletedTutorial, isFalse);

    // Sandbox button marks feedback without touching real FSRS progress
    await tester.tap(find.text('學會'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('已標記：學會（範例）'), findsOneWidget);

    // Advance to Step 2 -> Flip card
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('翻面與字根'), findsOneWidget);
    await tester.tap(find.text('提示'));
    await tester.pumpAndSettle();
    expect(find.text('im- + ply'), findsOneWidget);

    // Advance to Step 3 (Lists) -> Step 4 (Chinese Front)
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('我的清單'), findsWidgets);

    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('中文封面'), findsOneWidget);
    expect(find.text('[v.] 暗示，意味著'), findsOneWidget);

    // Toggle Chinese -> English
    await tester.tap(find.text('中'));
    await tester.pumpAndSettle();
    expect(find.text('imply'), findsOneWidget);

    // Advance to Step 5 (Ready)
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('準備好了'), findsOneWidget);

    // Complete tutorial & verify replay reset
    await tester.tap(find.text('開始使用'));
    await tester.pumpAndSettle();
    expect(settingsNotifier.state.hasCompletedTutorial, isTrue);

    settingsNotifier.resetTutorial();
    expect(settingsNotifier.state.hasCompletedTutorial, isFalse);
  });
}
