import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocallow/data/models/vocab_models.dart';
import 'package:vocallow/domain/srs/fsrs_service.dart';
import 'package:vocallow/state/app_providers.dart';

ExamQuestion _q(int year, int no, String word) => ExamQuestion(
      examYear: year,
      section: '詞彙題',
      questionNo: no,
      role: 'option',
      targetSurface: word,
      stemEn: 'Sample stem ______.',
      options: const <ExamOption>[],
      answerLabel: 'A',
    );

VocabWord _w(
  String key,
  int level, {
  List<ExamQuestion> exams = const <ExamQuestion>[],
}) =>
    VocabWord(
      wordKey: key,
      rawHeadword: key.split('::').first,
      word: key.split('::').first,
      pos: 'n.',
      zhMeaning: '[n.] 測試',
      gsatLevel: level,
      examQuestions: exams,
    );

void main() {
  test('AppSettings.prioritizeHighFreq defaults false and toggles cleanly', () {
    final notifier = AppSettingsNotifier(persist: false);
    expect(notifier.state.prioritizeHighFreq, isFalse);

    notifier.setPrioritizeHighFreq(true);
    expect(notifier.state.prioritizeHighFreq, isTrue);

    notifier.setPrioritizeHighFreq(false);
    expect(notifier.state.prioritizeHighFreq, isFalse);
  });

  test('highFreqWords & buildHighFreqDeck only include Lv.3–6 exam words', () {
    final lv2Exam = _w('take::v', 2, exams: <ExamQuestion>[_q(110, 1, 'take')]);
    final lv3One = _w('trace::v', 3, exams: <ExamQuestion>[_q(111, 2, 'trace')]);
    final lv3Three = _w(
      'credit::n',
      3,
      exams: <ExamQuestion>[
        _q(108, 1, 'credit'),
        _q(110, 3, 'credit'),
        _q(113, 4, 'credit'),
      ],
    );
    final lv4NoExam = _w('alpha::n', 4);
    final lv5One = _w('glare::v', 5, exams: <ExamQuestion>[_q(112, 5, 'glare')]);

    final seedState = VocabStoreState(
      words: <VocabWord>[lv2Exam, lv3One, lv3Three, lv4NoExam, lv5One],
      morphemes: const <MorphemeItem>[],
      progressByKey: const <String, WordProgress>{},
      todayReviewedCount: 0,
      streakDays: 0,
      weeklyReviewCounts: const <int>[0, 0, 0, 0, 0, 0, 0],
      vocabPackTitle: 'test',
      vocabPackVersion: '1.0.0',
    );

    expect(
      seedState.highFreqWords.map((w) => w.wordKey).toSet(),
      <String>{'trace::v', 'credit::n', 'glare::v'},
    );
    expect(seedState.unlearnedHighFreqCount, 3);

    final settingsNotifier = AppSettingsNotifier(persist: false)
      ..setPrioritizeHighFreq(true)
      ..setShuffleNewWords(false);

    final container = ProviderContainer(
      overrides: <Override>[
        appSettingsProvider.overrideWith((_) => settingsNotifier),
        vocabStoreProvider.overrideWith(
          (ref) => VocabStoreNotifier(ref)..state = seedState,
        ),
      ],
    );
    addTearDown(container.dispose);

    final deck = container.read(vocabStoreProvider.notifier).buildHighFreqDeck();
    expect(deck.wordKeys.first, 'credit::n');
    expect(deck.wordKeys.length, 3);
    expect(deck.wordKeys.contains('take::v'), isFalse);
    expect(deck.wordKeys.contains('alpha::n'), isFalse);
  });

  test('buildLevelDeck skips non-due tomorrow-scheduled learning words', () {
    final now = DateTime.now().toUtc();
    final tomorrow = now.add(const Duration(days: 1));
    final yesterday = now.subtract(const Duration(days: 1));

    final fsrs = FsrsService();
    final reqResult = fsrs.review(
      current: WordProgress(
        wordKey: 'deferred::n',
        status: WordLearningStatus.learning,
        dueAt: now,
      ),
      decision: SwipeDecision.known,
      isRequeueAttempt: true,
      now: now,
    );
    expect(reqResult.updatedProgress.dueAt!.isAfter(now), isTrue);

    final wDeferred = _w('deferred::n', 3);
    final wDue = _w('due::n', 3);
    final wNew = _w('fresh::n', 3);
    final wLearned = _w('mastered::n', 3);

    final seedState = VocabStoreState(
      words: <VocabWord>[wDeferred, wDue, wNew, wLearned],
      morphemes: const <MorphemeItem>[],
      progressByKey: <String, WordProgress>{
        'deferred::n': reqResult.updatedProgress,
        'due::n': WordProgress(
          wordKey: 'due::n',
          status: WordLearningStatus.learning,
          dueAt: yesterday,
        ),
        'mastered::n': WordProgress(
          wordKey: 'mastered::n',
          status: WordLearningStatus.learned,
          dueAt: tomorrow,
        ),
      },
      todayReviewedCount: 0,
      streakDays: 0,
      weeklyReviewCounts: const <int>[0, 0, 0, 0, 0, 0, 0],
      vocabPackTitle: 'test',
      vocabPackVersion: '1.0.0',
    );

    final container = ProviderContainer(
      overrides: <Override>[
        vocabStoreProvider.overrideWith(
          (ref) => VocabStoreNotifier(ref)..state = seedState,
        ),
      ],
    );
    addTearDown(container.dispose);

    final deck = container.read(vocabStoreProvider.notifier).buildLevelDeck(3);
    expect(deck.wordKeys, containsAll(<String>['due::n', 'fresh::n']));
    expect(deck.wordKeys, isNot(contains('deferred::n')));
    expect(deck.wordKeys, isNot(contains('mastered::n')));
    expect(deck.wordKeys.first, 'due::n');
  });
}
