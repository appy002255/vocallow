import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/passage_models.dart';
import '../../theme/marshmallow_theme.dart';
import '../../widgets/squishy_tap.dart';

/// Interactive Cloze (二、綜合測驗) & Fill-in-the-Blank (三、文意選填) practice screen.
class PassageQuizScreen extends ConsumerStatefulWidget {
  const PassageQuizScreen({
    super.key,
    required this.passages,
    this.initialIndex = 0,
  });

  final List<ExamPassage> passages;
  final int initialIndex;

  @override
  ConsumerState<PassageQuizScreen> createState() => _PassageQuizScreenState();
}

class _PassageQuizScreenState extends ConsumerState<PassageQuizScreen> {
  late int _passageIndex;
  final Map<int, String> _selectedByQno = <int, String>{};
  int? _activeQno;
  bool _submitted = false;
  bool _showTranslation = false;

  ExamPassage get _passage => widget.passages[_passageIndex];

  @override
  void initState() {
    super.initState();
    _passageIndex = widget.initialIndex.clamp(0, widget.passages.length - 1);
    _resetForCurrentPassage();
  }

  void _resetForCurrentPassage() {
    _selectedByQno.clear();
    _submitted = false;
    _showTranslation = false;
    _activeQno = _passage.blanks.isNotEmpty
        ? _passage.blanks.first.questionNo
        : null;
  }

  void _selectAnswer(int qno, String label) {
    if (_submitted) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_passage.section == PassageSectionType.fillBlank) {
        // One-to-one mapping in Fill-in-the-Blank: clear if used elsewhere.
        _selectedByQno.removeWhere((_, v) => v == label);
      }
      _selectedByQno[qno] = label;

      // Auto-advance to next unanswered blank
      final blanks = _passage.blanks;
      final curIdx = blanks.indexWhere((b) => b.questionNo == qno);
      for (var step = 1; step <= blanks.length; step++) {
        final cand = blanks[(curIdx + step) % blanks.length];
        if (!_selectedByQno.containsKey(cand.questionNo)) {
          _activeQno = cand.questionNo;
          return;
        }
      }
    });
  }

  void _clearBlank(int qno) {
    if (_submitted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedByQno.remove(qno);
      _activeQno = qno;
    });
  }

  void _submit() {
    if (_submitted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _submitted = true;
    });
  }

  void _goToPassage(int nextIdx) {
    if (nextIdx < 0 || nextIdx >= widget.passages.length) return;
    setState(() {
      _passageIndex = nextIdx;
      _resetForCurrentPassage();
    });
  }

  String _optionTextFor(PassageBlank blank, String label) {
    if (_passage.section == PassageSectionType.fillBlank) {
      for (final o in _passage.wordBank) {
        if (o.label == label) return o.text;
      }
    } else {
      for (final o in blank.options) {
        if (o.label == label) return o.text;
      }
    }
    return label;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final p = _passage;
    final blanks = p.blanks;
    final answeredCount = _selectedByQno.length;
    final correctCount = _submitted
        ? blanks
            .where((b) => _selectedByQno[b.questionNo] == b.answerLabel)
            .length
        : 0;

    return Scaffold(
      backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: '返回',
                    child: SquishyTap(
                      pressedScale: 0.90,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.bgSurface,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          LucideIcons.arrowLeft,
                          size: 18,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${p.examYear} ${p.section.labelZh}',
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          p.titleZh,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.bgSurface,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      _submitted
                          ? '$correctCount / ${blanks.length}'
                          : '$answeredCount / ${blanks.length}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: _submitted
                            ? theme.brandSoftText
                            : theme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Passage + Review Explanations
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                physics: const BouncingScrollPhysics(),
                children: <Widget>[
                  // Frameless passage directly on canvas
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildInteractivePassageText(theme, p),
                      if (_submitted) ...<Widget>[
                        const SizedBox(height: 14),
                        Divider(
                          height: 1,
                          color: theme.borderSubtle.withValues(alpha: 0.45),
                        ),
                        const SizedBox(height: 10),
                        SquishyTap(
                          onTap: () => setState(
                            () => _showTranslation = !_showTranslation,
                          ),
                          child: Row(
                            children: <Widget>[
                              Text(
                                _showTranslation ? '收合全文翻譯' : '展開全文翻譯',
                                style: TextStyle(
                                  color: theme.brandSoftText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                _showTranslation
                                    ? LucideIcons.chevronUp
                                    : LucideIcons.chevronDown,
                                size: 16,
                                color: theme.brandSoftText,
                              ),
                            ],
                          ),
                        ),
                        if (_showTranslation) ...<Widget>[
                          const SizedBox(height: 10),
                          Text(
                            p.translationZh,
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontSize: 13.5,
                              height: 1.65,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),

                  // Graded Per-Blank Explanations
                  if (_submitted) ...<Widget>[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: theme.bgSurface,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          for (var i = 0; i < blanks.length; i++) ...<Widget>[
                            if (i > 0)
                              Divider(
                                height: 18,
                                color:
                                    theme.borderSubtle.withValues(alpha: 0.45),
                              ),
                            _buildGradedBlankRow(theme, blanks[i]),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Bottom Answering Deck (rounded bgSurface sheet)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              decoration: BoxDecoration(
                color: theme.bgSurface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(MarshmallowRadii.sheet),
                ),
              ),
              child: _submitted
                  ? _buildPostSubmitBar(theme)
                  : _buildAnsweringPanel(theme, p),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractivePassageText(
    MarshmallowTheme theme,
    ExamPassage p,
  ) {
    final blankRe = RegExp(r'\{\{(\d+)\}\}');
    final spans = <InlineSpan>[];
    var cursor = 0;

    final blankByQno = <int, PassageBlank>{
      for (final b in p.blanks) b.questionNo: b,
    };

    for (final m in blankRe.allMatches(p.passageEn)) {
      if (m.start > cursor) {
        spans.add(
          TextSpan(
            text: p.passageEn.substring(cursor, m.start),
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: 15,
              height: 1.75,
            ),
          ),
        );
      }
      final qno = int.tryParse(m.group(1) ?? '') ?? 0;
      final blank = blankByQno[qno];
      final selectedLabel = _selectedByQno[qno];
      final isActive = !_submitted && _activeQno == qno;
      final isCorrect =
          _submitted && blank != null && selectedLabel == blank.answerLabel;

      String pillLabel;
      if (_submitted && blank != null) {
        final ansWord = _optionTextFor(blank, blank.answerLabel);
        pillLabel = '$qno $ansWord';
      } else if (selectedLabel != null && blank != null) {
        pillLabel = '$qno ${_optionTextFor(blank, selectedLabel)}';
      } else {
        pillLabel = ' $qno ';
      }

      Color bg;
      Color fg;
      if (_submitted) {
        bg = isCorrect ? theme.known.bg : theme.unknown.bg;
        fg = isCorrect ? theme.known.text : theme.unknown.text;
      } else if (isActive) {
        bg = theme.brandSoftBg;
        fg = theme.brandSoftText;
      } else if (selectedLabel != null) {
        bg = theme.bgSurfaceSecondary;
        fg = theme.textPrimary;
      } else {
        bg = theme.bgSurfaceSecondary;
        fg = theme.textSecondary;
      }

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GestureDetector(
            onTap: () {
              if (_submitted) return;
              if (selectedLabel != null &&
                  p.section == PassageSectionType.fillBlank &&
                  isActive) {
                _clearBlank(qno);
              } else {
                setState(() => _activeQno = qno);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              child: Text(
                pillLabel,
                style: TextStyle(
                  color: fg,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      );
      cursor = m.end;
    }

    if (cursor < p.passageEn.length) {
      spans.add(
        TextSpan(
          text: p.passageEn.substring(cursor),
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 15,
            height: 1.75,
          ),
        ),
      );
    }

    return Text.rich(TextSpan(children: spans));
  }

  Widget _buildAnsweringPanel(MarshmallowTheme theme, ExamPassage p) {
    final activeQ = _activeQno ?? p.blanks.first.questionNo;
    final activeBlank = p.blanks.firstWhere(
      (b) => b.questionNo == activeQ,
      orElse: () => p.blanks.first,
    );
    final selected = _selectedByQno[activeQ];
    final allAnswered = _selectedByQno.length == p.blanks.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Blank switcher pills + Submit CTA
        Row(
          children: <Widget>[
            Expanded(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context)
                    .copyWith(scrollbars: false),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: p.blanks.map((b) {
                      final isCur = b.questionNo == activeQ;
                      final done = _selectedByQno.containsKey(b.questionNo);
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SquishyTap(
                          onTap: () =>
                              setState(() => _activeQno = b.questionNo),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isCur
                                  ? theme.brandSoftBg
                                  : theme.bgSurfaceSecondary,
                              borderRadius: BorderRadius.circular(
                                MarshmallowRadii.pill,
                              ),
                            ),
                            child: Text(
                              '${b.questionNo}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isCur
                                    ? theme.brandSoftText
                                    : (done
                                        ? theme.textPrimary
                                        : theme.textTertiary),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SquishyTap(
              onTap: allAnswered ? _submit : null,
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color:
                      allAnswered ? theme.brandSoftBg : theme.bgSurfaceSecondary,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
                alignment: Alignment.center,
                child: Text(
                  '交卷',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: allAnswered
                        ? theme.brandSoftText
                        : theme.textTertiary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (p.section == PassageSectionType.cloze)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: activeBlank.options.map((opt) {
              final isPicked = selected == opt.label;
              return SquishyTap(
                onTap: () => _selectAnswer(activeQ, opt.label),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isPicked
                        ? theme.brandSoftBg
                        : theme.bgSurfaceSecondary,
                    borderRadius:
                        BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isPicked
                              ? theme.brandSoftText
                              : theme.textTertiary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        opt.text,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: isPicked
                              ? theme.brandSoftText
                              : theme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(growable: false),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: p.wordBank.map((opt) {
              final usedElsewhere = _selectedByQno.entries.any(
                (e) => e.value == opt.label && e.key != activeQ,
              );
              final isPickedHere = selected == opt.label;
              return SquishyTap(
                onTap: () => isPickedHere
                    ? _clearBlank(activeQ)
                    : _selectAnswer(activeQ, opt.label),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isPickedHere
                        ? theme.brandSoftBg
                        : theme.bgSurfaceSecondary,
                    borderRadius:
                        BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isPickedHere
                              ? theme.brandSoftText
                              : theme.textTertiary,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        opt.text,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          decoration:
                              usedElsewhere ? TextDecoration.lineThrough : null,
                          color: isPickedHere
                              ? theme.brandSoftText
                              : (usedElsewhere
                                  ? theme.textTertiary
                                  : theme.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(growable: false),
          ),
      ],
    );
  }

  Widget _buildGradedBlankRow(MarshmallowTheme theme, PassageBlank blank) {
    final picked = _selectedByQno[blank.questionNo];
    final isCorrect = picked == blank.answerLabel;
    final ansText = _optionTextFor(blank, blank.answerLabel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isCorrect ? theme.known.bg : theme.unknown.bg,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              child: Text(
                '${blank.questionNo} · ${blank.answerLabel} $ansText',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isCorrect ? theme.known.text : theme.unknown.text,
                ),
              ),
            ),
            if (!isCorrect && picked != null) ...<Widget>[
              const SizedBox(width: 8),
              Text(
                '你選 $picked',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.textTertiary,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          blank.explanationZh,
          style: TextStyle(
            color: theme.textSecondary,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPostSubmitBar(MarshmallowTheme theme) {
    final hasPrev = _passageIndex > 0;
    final hasNext = _passageIndex + 1 < widget.passages.length;
    return Row(
      children: <Widget>[
        if (hasPrev)
          SquishyTap(
            onTap: () => _goToPassage(_passageIndex - 1),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: theme.bgSurfaceSecondary,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              alignment: Alignment.center,
              child: Text(
                '上一篇',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
            ),
          )
        else
          const SizedBox.shrink(),
        const Spacer(),
        SquishyTap(
          onTap: () => setState(_resetForCurrentPassage),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: theme.bgSurfaceSecondary,
              borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
            ),
            alignment: Alignment.center,
            child: Text(
              '重寫',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
          ),
        ),
        if (hasNext) ...<Widget>[
          const SizedBox(width: 8),
          SquishyTap(
            onTap: () => _goToPassage(_passageIndex + 1),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: theme.brandSoftBg,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              alignment: Alignment.center,
              child: Text(
                '下一篇',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: theme.brandSoftText,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
