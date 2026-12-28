import 'package:flutter_test/flutter_test.dart';
import 'package:vocallow/data/models/vocab_models.dart';
import 'package:vocallow/state/app_providers.dart';
import 'package:vocallow/utils/word_list_transfer.dart';

void main() {
  group('WordListsNotifier CRUD & multi-list membership', () {
    test('create, trim/truncate name, rename, and delete list', () async {
      final notifier = WordListsNotifier(autoLoad: false);

      // Empty name is rejected
      expect(await notifier.createList('   '), isNull);
      expect(notifier.state, isEmpty);

      // Name is trimmed and capped at 20 characters
      final created = await notifier.createList(
        '  12345678901234567890EXTRA  ',
      );
      expect(created, isNotNull);
      expect(created!.name, '12345678901234567890');
      expect(notifier.state.length, 1);

      // Rename
      await notifier.renameList(created.id, '  模考易錯字  ');
      expect(notifier.byId(created.id)?.name, '模考易錯字');

      // Delete
      await notifier.deleteList(created.id);
      expect(notifier.state, isEmpty);
      expect(notifier.byId(created.id), isNull);
    });

    test('one word can belong to multiple lists without duplicating', () async {
      final notifier = WordListsNotifier(autoLoad: false);
      final listA = (await notifier.createList('這週小考'))!;
      final listB = (await notifier.createList('作文好用字'))!;

      await notifier.addWord(listA.id, 'ability');
      await notifier.addWord(listA.id, 'ability'); // duplicate ignored
      await notifier.addWord(listB.id, 'ability');
      await notifier.addWord(listB.id, 'author');

      expect(notifier.byId(listA.id)?.wordKeys, <String>['ability']);
      expect(notifier.byId(listB.id)?.wordKeys, <String>['ability', 'author']);
      expect(
        notifier.listsContaining('ability').map((l) => l.id).toSet(),
        <String>{listA.id, listB.id},
      );

      // Deleting listA does not remove 'ability' from listB
      await notifier.deleteList(listA.id);
      expect(notifier.byId(listB.id)?.contains('ability'), isTrue);
      expect(
        notifier.listsContaining('ability').map((l) => l.id).toList(),
        <String>[listB.id],
      );
    });

    test('toggleWord adds and removes cleanly', () async {
      final notifier = WordListsNotifier(autoLoad: false);
      final list = (await notifier.createList('收藏延伸'))!;

      await notifier.toggleWord(list.id, 'abandon');
      expect(notifier.byId(list.id)?.contains('abandon'), isTrue);

      await notifier.toggleWord(list.id, 'abandon');
      expect(notifier.byId(list.id)?.contains('abandon'), isFalse);
    });

    test('restoreWordAt puts removed word back at original index', () async {
      final notifier = WordListsNotifier(autoLoad: false);
      final list = (await notifier.createList('復原測試'))!;

      await notifier.addWord(list.id, 'alpha');
      await notifier.addWord(list.id, 'beta');
      await notifier.addWord(list.id, 'gamma');

      await notifier.removeWord(list.id, 'beta');
      expect(notifier.byId(list.id)?.wordKeys, <String>['alpha', 'gamma']);

      await notifier.restoreWordAt(list.id, 'beta', 1);
      expect(notifier.byId(list.id)?.wordKeys, <String>['alpha', 'beta', 'gamma']);

      // Duplicate restore is ignored
      await notifier.restoreWordAt(list.id, 'beta', 0);
      expect(notifier.byId(list.id)?.wordKeys, <String>['alpha', 'beta', 'gamma']);
    });

    test('WordListModel JSON round-trip preserves fields', () {
      final original = WordListModel(
        id: 'list_1',
        name: '模考易錯字',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        wordKeys: const <String>['abandon', 'ability'],
      );
      final decoded = WordListModel.fromJson(original.toJson());
      expect(decoded.id, original.id);
      expect(decoded.name, original.name);
      expect(decoded.createdAt, original.createdAt);
      expect(decoded.wordKeys, original.wordKeys);
    });

    test('createListWithWords and addWords batch-insert uniquely', () async {
      final notifier = WordListsNotifier(autoLoad: false);
      final created = await notifier.createListWithWords(
        '  閱讀測驗生字  ',
        const <String>['abandon::v', 'sincerity::n', 'abandon::v', '  '],
      );
      expect(created, isNotNull);
      expect(created!.name, '閱讀測驗生字');
      expect(created.wordKeys, <String>['abandon::v', 'sincerity::n']);

      final added = await notifier.addWords(
        created.id,
        const <String>['sincerity::n', 'commit::v', 'require::v', 'commit::v'],
      );
      expect(added, 2);
      expect(
        notifier.byId(created.id)?.wordKeys,
        <String>['abandon::v', 'sincerity::n', 'commit::v', 'require::v'],
      );
    });
  });

  group('WordListTransferCodec & WordTextExtractor', () {
    test('share code round-trips even when wrapped in chat text', () {
      final list = WordListModel(
        id: 'list_share',
        name: '模考易錯字',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        wordKeys: const <String>['abandon::v', 'sincerity::n', 'abandon::v'],
      );
      final code = WordListTransferCodec.encodeShareCode(list);
      expect(code.startsWith(WordListTransferCodec.shareCodePrefix), isTrue);

      final chatWrapped = '同學這是我整理的清單：\n$code\n記得背！';
      final decoded = WordListTransferCodec.tryDecode(chatWrapped);
      expect(decoded, isNotNull);
      expect(decoded!.sourceType, 'share_code');
      expect(decoded.name, '模考易錯字');
      expect(decoded.wordKeys, <String>['abandon::v', 'sincerity::n']);
    });

    test('JSON file export round-trips and filters unknown wordKeys', () {
      final list = WordListModel(
        id: 'list_json',
        name: '小考範圍',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        wordKeys: const <String>['commit::v', 'nonexistent::n'],
      );
      final jsonStr = WordListTransferCodec.encodeJsonFile(list);
      final decoded = WordListTransferCodec.tryDecode(jsonStr);
      expect(decoded, isNotNull);
      expect(decoded!.sourceType, 'json_file');
      expect(decoded.name, '小考範圍');

      const dict = <VocabWord>[
        VocabWord(
          wordKey: 'commit::v',
          rawHeadword: 'commit',
          word: 'commit',
          pos: 'v.',
          zhMeaning: '[v.] 承諾，犯錯',
          gsatLevel: 4,
        ),
      ];
      final resolved =
          WordListTransferCodec.resolveWordKeys(decoded.wordKeys, dict);
      expect(resolved.validWords.map((w) => w.wordKey).toList(), <String>['commit::v']);
      expect(resolved.skippedCount, 1);
    });

    test('WordTextExtractor extracts lemmatized words and skips URLs', () {
      const dict = <VocabWord>[
        VocabWord(
          wordKey: 'commit::v',
          rawHeadword: 'commit',
          word: 'commit',
          pos: 'v.',
          zhMeaning: '[v.] 承諾，犯錯',
          gsatLevel: 4,
        ),
        VocabWord(
          wordKey: 'require::v',
          rawHeadword: 'require',
          word: 'require',
          pos: 'v.',
          zhMeaning: '[v.] 需要，要求',
          gsatLevel: 3,
        ),
        VocabWord(
          wordKey: 'good::adj',
          rawHeadword: 'good',
          word: 'good',
          pos: 'adj.',
          zhMeaning: '[adj.] 好的',
          gsatLevel: 1,
        ),
      ];

      const sampleText = '''
      Visit https://example.com/requirements for details.
      She committed to meeting all requirements with good results!
      Shakespeare also wrote here.
      ''';

      final result = WordTextExtractor.extract(sampleText, dict);
      expect(
        result.matchedWords.map((w) => w.wordKey).toList(),
        <String>['commit::v', 'require::v', 'good::adj'],
      );
      expect(result.unmatchedTokens, contains('shakespeare'));
      expect(result.unmatchedTokens, isNot(contains('https')));
    });

    test('VL2 compact share code round-trips and is much shorter than v1', () {
      final dict = List<VocabWord>.generate(
        200,
        (i) => VocabWord(
          wordKey: 'word_${i.toString().padLeft(3, '0')}::v_n',
          rawHeadword: 'word$i',
          word: 'word$i',
          pos: 'v./n.',
          zhMeaning: '[v.] 單字 $i',
          gsatLevel: (i % 6) + 1,
        ),
      );
      final list = WordListModel(
        id: 'list_v2',
        name: '段考範圍',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        wordKeys: List<String>.generate(
          24,
          (i) => dict[i * 7].wordKey,
        ),
      );

      final v1 = WordListTransferCodec.encodeShareCode(list);
      final v2 = WordListTransferCodec.encodeCompactShareCode(list, dict);
      expect(v2.startsWith(WordListTransferCodec.compactPrefix), isTrue);
      expect(v2.length, lessThan(v1.length ~/ 3));

      final decoded = WordListTransferCodec.tryDecode(
        '傳給你：$v2',
        dictionary: dict,
      );
      expect(decoded, isNotNull);
      expect(decoded!.sourceType, 'share_code_v2');
      expect(decoded.name, '段考範圍');
      expect(decoded.wordKeys.toSet(), list.wordKeys.toSet());
    });
  });
}
