import 'package:flutter_test/flutter_test.dart';
import 'package:vocallow/data/models/vocab_models.dart';
import 'package:vocallow/state/app_providers.dart';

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
  });
}
