import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocallow/data/models/passage_models.dart';

void main() {
  test('gsat_passages.json loads all 35 passages & 225 blanks cleanly', () {
    final file = File('assets/db/gsat_passages.json');
    expect(file.existsSync(), isTrue);

    final decoded =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final rawList = decoded['passages'] as List<dynamic>;
    final passages = rawList
        .whereType<Map<String, dynamic>>()
        .map(ExamPassage.fromJson)
        .toList(growable: false);

    expect(passages.length, 35);
    final totalBlanks = passages.fold<int>(0, (sum, p) => sum + p.blanks.length);
    expect(totalBlanks, 225);

    for (final p in passages) {
      expect(p.titleZh.isNotEmpty, isTrue);
      expect(p.translationZh.isNotEmpty, isTrue);
      expect(p.translationZh.contains('...'), isFalse);
      if (p.section == PassageSectionType.fillBlank) {
        expect(p.wordBank.length, 10);
      }
      for (final b in p.blanks) {
        expect(b.answerLabel.isNotEmpty, isTrue);
        expect(b.explanationZh.isNotEmpty, isTrue);
        expect(b.explanationZh.contains('...'), isFalse);
        expect(p.passageEn.contains('{{${b.questionNo}}}'), isTrue);
      }
    }
  });
}
