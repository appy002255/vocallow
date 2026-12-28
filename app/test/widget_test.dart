import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vocallow/data/models/vocab_models.dart';
import 'package:vocallow/features/quiz/random_quiz_screen.dart';
import 'package:vocallow/main.dart';
import 'package:vocallow/services/pwa_install_service.dart';
import 'package:vocallow/state/app_providers.dart';
import 'package:vocallow/theme/marshmallow_theme.dart';
import 'package:vocallow/utils/syllable_splitter.dart';
import 'package:vocallow/utils/word_decomposition.dart';
import 'package:vocallow/widgets/animated_count_text.dart';
import 'package:vocallow/widgets/particle_burst.dart';
import 'package:vocallow/widgets/pwa_install_banner.dart';

void main() {
  testWidgets('GXTRO Vocallow boots to Home Dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: VocallowApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GXTRO Vocallow'), findsOneWidget);
    expect(find.text('首頁'), findsOneWidget);
    expect(find.text('單字庫'), findsOneWidget);
    expect(find.text('進度'), findsOneWidget);
  });

  testWidgets('PwaInstallBanner adapts for iOS Safari and hides in standalone', (
    WidgetTester tester,
  ) async {
    const iosStatus = PwaInstallStatus(
      isWeb: true,
      isStandalone: false,
      isIos: true,
      isIosSafari: true,
      isInAppBrowser: false,
      canNativeInstall: false,
      isDismissedRecently: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: MarshmallowTheme.buildThemeData(MarshmallowTheme.light),
        home: const Scaffold(
          body: PwaInstallBanner(overrideStatus: iosStatus),
        ),
      ),
    );

    expect(find.text('加入 iPhone 主畫面'), findsOneWidget);
    expect(find.text('看教學'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: MarshmallowTheme.buildThemeData(MarshmallowTheme.light),
        home: const Scaffold(
          body: PwaInstallBanner(
            overrideStatus: PwaInstallStatus.unsupported(),
          ),
        ),
      ),
    );

    expect(find.text('加入 iPhone 主畫面'), findsNothing);
  });

  test('computeDailyStats starts at 0 and tracks consecutive streak accurately', () {
    final empty = computeDailyStats(
      const <String, int>{},
      now: DateTime(2026, 5, 10, 14, 0),
    );
    expect(empty.todayCount, 0);
    expect(empty.streakDays, 0);
    expect(empty.weeklyCounts, const <int>[0, 0, 0, 0, 0, 0, 0]);

    final threeDayStreak = computeDailyStats(
      const <String, int>{
        '2026-05-08': 5,
        '2026-05-09': 12,
        '2026-05-10': 3,
      },
      now: DateTime(2026, 5, 10, 14, 0),
    );
    expect(threeDayStreak.todayCount, 3);
    expect(threeDayStreak.streakDays, 3);
    expect(threeDayStreak.weeklyCounts, const <int>[0, 0, 0, 0, 5, 12, 3]);
  });

  test('AppSettings defaults shuffleNewWords to true and store starts with 0 stats', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(appSettingsProvider).shuffleNewWords, isTrue);

    final store = container.read(vocabStoreProvider);
    expect(store.todayReviewedCount, 0);
    expect(store.streakDays, 0);
    expect(store.weeklyReviewCounts, const <int>[0, 0, 0, 0, 0, 0, 0]);

    final deckA = container
        .read(vocabStoreProvider.notifier)
        .buildDailyMixDeck(limit: 20, seed: 42);
    expect(deckA.wordKeys, isNotEmpty);
  });

  test('splitEnglishSyllables splits multi-syllable base words cleanly', () {
    expect(splitEnglishSyllables('above'), const <String>['a', 'bove']);
    expect(splitEnglishSyllables('apple'), const <String>['ap', 'ple']);
    expect(splitEnglishSyllables('garden'), const <String>['gar', 'den']);
    expect(splitEnglishSyllables('cat'), const <String>['cat']);
    expect(splitEnglishSyllables('bucket'), const <String>['buck', 'et']);
    expect(
      splitEnglishSyllables('acknowledge'),
      const <String>['ac', 'knowl', 'edge'],
    );
    expect(
      splitEnglishSyllables('nickname'),
      const <String>['nick', 'name'],
    );
    expect(splitEnglishSyllables('bathroom'), const <String>['bath', 'room']);
    expect(splitEnglishSyllables('daughter'), const <String>['daugh', 'ter']);
    expect(
      splitEnglishSyllables('flashlight'),
      const <String>['flash', 'light'],
    );
    expect(
      splitEnglishSyllables('technical'),
      const <String>['tech', 'ni', 'cal'],
    );
  });

  test('dailyMixLevels filters deck and generateLevelVocabQuiz produces 4 options', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final settingsNotifier = container.read(appSettingsProvider.notifier);
    settingsNotifier.setDailyMixLevels(const <int>{4, 5});
    expect(container.read(appSettingsProvider).dailyMixLevels, const <int>{4, 5});

    // Guard: toggling off the last remaining level is ignored
    settingsNotifier.toggleDailyMixLevel(4);
    expect(container.read(appSettingsProvider).dailyMixLevels, const <int>{5});
    settingsNotifier.toggleDailyMixLevel(5);
    expect(container.read(appSettingsProvider).dailyMixLevels, const <int>{5});

    final store = container.read(vocabStoreProvider);
    final quiz = generateLevelVocabQuiz(
      store: store,
      levels: const <int>{1, 2, 3, 4, 5, 6},
      style: VocabQuizStyle.enToZh,
      count: 5,
      seed: 7,
    );
    expect(quiz, isNotEmpty);
    expect(quiz.first.options.length, 4);
  });

  test('decomposeWordLayer peels reversible -> reverse + ible and saves anchors', () {
    const reverseWord = VocabWord(
      wordKey: 'reverse::v_adj',
      rawHeadword: 'reverse',
      word: 'reverse',
      pos: 'v./adj.',
      zhMeaning: '反轉、相反的',
      gsatLevel: 5,
      morphemes: <WordMorphemeChip>[
        WordMorphemeChip(
          morphemeKey: 'prefix:re-',
          type: MorphemeType.prefix,
          canonicalForm: 're-',
          meaningZh: '向後、再',
          matchedSurface: 're',
          orderIndex: 0,
        ),
        WordMorphemeChip(
          morphemeKey: 'root:vers',
          type: MorphemeType.root,
          canonicalForm: 'vers/vert',
          meaningZh: '轉變、改變',
          matchedSurface: 'vers',
          orderIndex: 1,
        ),
      ],
    );
    const reversibleWord = VocabWord(
      wordKey: 'reversible::adj',
      rawHeadword: 'reversible',
      word: 'reversible',
      pos: 'adj.',
      zhMeaning: '可逆的',
      gsatLevel: 6,
    );
    const fakeStore = VocabStoreState(
      words: <VocabWord>[reverseWord, reversibleWord],
      morphemes: <MorphemeItem>[
        MorphemeItem(
          morphemeKey: 'suffix:-able',
          type: MorphemeType.suffix,
          canonicalForm: '-able/-ible',
          variants: <String>['able', 'ible'],
          meaningZh: '有能力的、可以的',
        ),
        MorphemeItem(
          morphemeKey: 'prefix:re-',
          type: MorphemeType.prefix,
          canonicalForm: 're-',
          variants: <String>['re'],
          meaningZh: '向後、再',
        ),
        MorphemeItem(
          morphemeKey: 'root:vers',
          type: MorphemeType.root,
          canonicalForm: 'vers/vert',
          variants: <String>['vers', 'vert'],
          meaningZh: '轉變、改變',
        ),
      ],
      progressByKey: <String, WordProgress>{},
      todayReviewedCount: 0,
      streakDays: 0,
      weeklyReviewCounts: <int>[0, 0, 0, 0, 0, 0, 0],
      vocabPackTitle: 'test',
      vocabPackVersion: '1',
    );

    final layer1 = decomposeWordLayer(fakeStore, reversibleWord);
    expect(layer1.length, 2);
    expect(layer1.first.role, DecompRole.baseWord);
    expect(layer1.first.linkedWord?.word, 'reverse');
    expect(layer1.last.role, DecompRole.suffix);

    final layer2 = decomposeWordLayer(fakeStore, reverseWord);
    expect(layer2.length, 2);
    expect(layer2.first.role, DecompRole.prefix);
    expect(layer2.last.role, DecompRole.root);
  });

  test('WordNet-verified decomposition handles convenient->convene and blocks false friends', () {
    const conveneWord = VocabWord(
      wordKey: 'convene::v',
      rawHeadword: 'convene',
      word: 'convene',
      pos: 'v.',
      zhMeaning: '召集，集合',
      gsatLevel: 6,
    );
    const convenientWord = VocabWord(
      wordKey: 'convenient::adj',
      rawHeadword: 'convenient',
      word: 'convenient',
      pos: 'adj.',
      zhMeaning: '方便的',
      gsatLevel: 1,
    );
    const flourWord = VocabWord(
      wordKey: 'flour::n',
      rawHeadword: 'flour',
      word: 'flour',
      pos: 'n.',
      zhMeaning: '麵粉',
      gsatLevel: 2,
    );
    const flourishWord = VocabWord(
      wordKey: 'flourish::v',
      rawHeadword: 'flourish',
      word: 'flourish',
      pos: 'v.',
      zhMeaning: '繁榮',
      gsatLevel: 6,
    );
    const manWord = VocabWord(
      wordKey: 'man::n',
      rawHeadword: 'man',
      word: 'man',
      pos: 'n.',
      zhMeaning: '男人',
      gsatLevel: 1,
    );
    const manageWord = VocabWord(
      wordKey: 'manage::v',
      rawHeadword: 'manage',
      word: 'manage',
      pos: 'v.',
      zhMeaning: '管理',
      gsatLevel: 3,
    );

    const store = VocabStoreState(
      words: <VocabWord>[
        conveneWord,
        convenientWord,
        flourWord,
        flourishWord,
        manWord,
        manageWord,
      ],
      morphemes: <MorphemeItem>[
        MorphemeItem(
          morphemeKey: 'suffix:-ant',
          type: MorphemeType.suffix,
          canonicalForm: '-ant/-ent',
          variants: <String>['ant', 'ent'],
          meaningZh: '形容詞：呈現…狀態的',
        ),
        MorphemeItem(
          morphemeKey: 'suffix:-ish',
          type: MorphemeType.suffix,
          canonicalForm: '-ish',
          variants: <String>['ish'],
          meaningZh: '形容詞：略帶…的',
        ),
        MorphemeItem(
          morphemeKey: 'suffix:-age',
          type: MorphemeType.suffix,
          canonicalForm: '-age',
          variants: <String>['age'],
          meaningZh: '名詞：集合、過程',
        ),
      ],
      progressByKey: <String, WordProgress>{},
      todayReviewedCount: 0,
      streakDays: 0,
      weeklyReviewCounts: <int>[0, 0, 0, 0, 0, 0, 0],
      vocabPackTitle: 'test',
      vocabPackVersion: '1',
    );

    // v8 audit removed misleading convenient -> convene derivation.
    expect(decomposeWordLayer(store, convenientWord), isEmpty);

    // False friends MUST NOT peel into flour or man
    expect(decomposeWordLayer(store, flourishWord), isEmpty);
    expect(decomposeWordLayer(store, manageWord), isEmpty);
  });

  test('Exam star/archive, dev seeding, and resetAllRecords work atomically', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(vocabStoreProvider.notifier);
    notifier.toggleExamStar('115_詞彙題_2');
    notifier.toggleExamArchive('115_詞彙題_2');
    notifier.devSeedStreakDays(7);

    var state = container.read(vocabStoreProvider);
    expect(state.examProgressFor('115_詞彙題_2').isStarred, isTrue);
    expect(state.examProgressFor('115_詞彙題_2').isArchived, isTrue);
    expect(state.streakDays, 7);

    notifier.resetAllRecords();
    state = container.read(vocabStoreProvider);
    expect(state.totalStarredExamCount, 0);
    expect(state.totalArchivedExamCount, 0);
    expect(state.streakDays, 0);
    expect(state.todayReviewedCount, 0);
  });

  testWidgets(
      'AnimatedCountText rolls digits directionally & MarshmallowBurst settles cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MarshmallowBurst(
            child: AnimatedCountText(value: 42, suffix: ' 字'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('42 字'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text(' 字'), findsOneWidget);

    // Verify carry (9 -> 10) and borrow (10 -> 9) transitions settle cleanly.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AnimatedCountText(value: 9, suffix: ' 字'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('9 字'), findsOneWidget);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AnimatedCountText(value: 10, suffix: ' 字'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('10 字'), findsOneWidget);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AnimatedCountText(value: 9, suffix: ' 字'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('9 字'), findsOneWidget);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MarshmallowBurst(
          child: AnimatedCountText(value: 18, suffix: ' 天'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('18 天'), findsOneWidget);
  });

  test('Curated decomposition blocks indivisible words, fixes airplane, and skips false-friend fallback', () {
    const airplane = VocabWord(
      wordKey: 'airplane::n',
      rawHeadword: 'airplane',
      word: 'airplane',
      pos: 'n.',
      zhMeaning: '飛機',
      gsatLevel: 1,
    );
    const family = VocabWord(
      wordKey: 'family::n',
      rawHeadword: 'family',
      word: 'family',
      pos: 'n.',
      zhMeaning: '家庭',
      gsatLevel: 1,
    );
    const fame = VocabWord(
      wordKey: 'fame::n',
      rawHeadword: 'fame',
      word: 'fame',
      pos: 'n.',
      zhMeaning: '名聲',
      gsatLevel: 3,
    );
    const missing = VocabWord(
      wordKey: 'missing::adj',
      rawHeadword: 'missing',
      word: 'missing',
      pos: 'adj.',
      zhMeaning: '失蹤的',
      gsatLevel: 3,
    );
    const sing = VocabWord(
      wordKey: 'sing::v',
      rawHeadword: 'sing',
      word: 'sing',
      pos: 'v.',
      zhMeaning: '唱歌',
      gsatLevel: 1,
    );
    const portWord = VocabWord(
      wordKey: 'port::n',
      rawHeadword: 'port',
      word: 'port',
      pos: 'n.',
      zhMeaning: '港口',
      gsatLevel: 2,
    );
    const report = VocabWord(
      wordKey: 'report::n_v',
      rawHeadword: 'report',
      word: 'report',
      pos: 'n./v.',
      zhMeaning: '報告',
      gsatLevel: 1,
      morphemes: <WordMorphemeChip>[
        WordMorphemeChip(
          morphemeKey: 'prefix:re-',
          type: MorphemeType.prefix,
          canonicalForm: 're-',
          meaningZh: '再、回',
          matchedSurface: 're',
          orderIndex: 0,
        ),
        WordMorphemeChip(
          morphemeKey: 'root:port',
          type: MorphemeType.root,
          canonicalForm: 'port',
          meaningZh: '搬運、攜帶',
          matchedSurface: 'port',
          orderIndex: 1,
        ),
      ],
    );

    const store = VocabStoreState(
      words: <VocabWord>[airplane, family, fame, missing, sing, portWord, report],
      morphemes: <MorphemeItem>[
        MorphemeItem(
          morphemeKey: 'prefix:re-',
          type: MorphemeType.prefix,
          canonicalForm: 're-',
          variants: <String>['re-'],
          meaningZh: '再、回',
        ),
        MorphemeItem(
          morphemeKey: 'prefix:mis-',
          type: MorphemeType.prefix,
          canonicalForm: 'mis-',
          variants: <String>['mis-'],
          meaningZh: '錯誤',
        ),
        MorphemeItem(
          morphemeKey: 'suffix:-ly',
          type: MorphemeType.suffix,
          canonicalForm: '-ly',
          variants: <String>['-ly'],
          meaningZh: '副詞',
        ),
        MorphemeItem(
          morphemeKey: 'root:port',
          type: MorphemeType.root,
          canonicalForm: 'port',
          variants: <String>['port'],
          meaningZh: '搬運、攜帶',
        ),
      ],
      progressByKey: <String, WordProgress>{},
      todayReviewedCount: 0,
      streakDays: 0,
      weeklyReviewCounts: <int>[0, 0, 0, 0, 0, 0, 0],
      vocabPackTitle: 'Test Pack',
      vocabPackVersion: '1.0.0',
    );

    final airPieces = decomposeWordLayer(store, airplane);
    expect(airPieces.length, 2);
    expect(airPieces[1].meaningZh, '平面／機翼');

    expect(decomposeWordLayer(store, family), isEmpty);
    expect(decomposeWordLayer(store, missing), isEmpty);

    final reportPieces = decomposeWordLayer(store, report);
    expect(reportPieces.length, 2);
    expect(reportPieces[1].role, DecompRole.root);
    expect(reportPieces[1].morphemeKey, 'root:port');
    expect(reportPieces[1].meaningZh, '搬運、攜帶');
  });
}
