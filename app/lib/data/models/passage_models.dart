/// Section type for post-Q10 GSAT reading/grammar passage groups.
enum PassageSectionType {
  cloze('綜合測驗'),
  fillBlank('文意選填');

  const PassageSectionType(this.labelZh);
  final String labelZh;

  static PassageSectionType fromLabel(String raw) {
    return raw == '文意選填' ? fillBlank : cloze;
  }
}

class PassageOption {
  const PassageOption({
    required this.label,
    required this.text,
    this.zh = '',
  });

  final String label;
  final String text;
  final String zh;

  factory PassageOption.fromJson(Map<String, dynamic> json) {
    return PassageOption(
      label: json['label'] as String? ?? '',
      text: json['text'] as String? ?? '',
      zh: json['zh'] as String? ?? '',
    );
  }
}

class PassageBlank {
  const PassageBlank({
    required this.questionNo,
    required this.answerLabel,
    required this.explanationZh,
    this.options = const <PassageOption>[],
  });

  final int questionNo;
  final String answerLabel;
  final String explanationZh;
  final List<PassageOption> options;

  factory PassageBlank.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['options'] as List<dynamic>? ?? const <dynamic>[];
    return PassageBlank(
      questionNo: json['question_no'] as int? ?? 0,
      answerLabel: json['answer_label'] as String? ?? '',
      explanationZh: json['explanation_zh'] as String? ?? '',
      options: rawOpts
          .whereType<Map<String, dynamic>>()
          .map(PassageOption.fromJson)
          .toList(growable: false),
    );
  }
}

class ExamPassage {
  const ExamPassage({
    required this.id,
    required this.examYear,
    required this.section,
    required this.startQ,
    required this.endQ,
    required this.titleZh,
    required this.passageEn,
    required this.translationZh,
    required this.blanks,
    this.wordBank = const <PassageOption>[],
  });

  final String id;
  final int examYear;
  final PassageSectionType section;
  final int startQ;
  final int endQ;
  final String titleZh;
  final String passageEn;
  final String translationZh;
  final List<PassageBlank> blanks;
  final List<PassageOption> wordBank;

  factory ExamPassage.fromJson(Map<String, dynamic> json) {
    final rawBlanks = json['blanks'] as List<dynamic>? ?? const <dynamic>[];
    final rawBank = json['word_bank'] as List<dynamic>? ?? const <dynamic>[];
    return ExamPassage(
      id: json['id'] as String? ?? '',
      examYear: json['exam_year'] as int? ?? 0,
      section: PassageSectionType.fromLabel(json['section'] as String? ?? ''),
      startQ: json['start_q'] as int? ?? 0,
      endQ: json['end_q'] as int? ?? 0,
      titleZh: json['title_zh'] as String? ?? '',
      passageEn: json['passage_en'] as String? ?? '',
      translationZh: json['translation_zh'] as String? ?? '',
      blanks: rawBlanks
          .whereType<Map<String, dynamic>>()
          .map(PassageBlank.fromJson)
          .toList(growable: false),
      wordBank: rawBank
          .whereType<Map<String, dynamic>>()
          .map(PassageOption.fromJson)
          .toList(growable: false),
    );
  }
}
