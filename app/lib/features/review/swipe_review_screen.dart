import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/models/vocab_models.dart';
import '../../domain/srs/fsrs_service.dart';
import '../../state/app_providers.dart';
import '../../theme/marshmallow_theme.dart';
import '../../utils/syllable_splitter.dart';
import '../../utils/word_decomposition.dart';
import '../../widgets/add_to_list_sheet.dart';
import '../../widgets/bookmark_icon.dart';
import '../../widgets/particle_burst.dart';
import '../../widgets/squishy_tap.dart';
import '../../widgets/star_icon.dart';

class _DeckCardSlot {
  const _DeckCardSlot({
    required this.slotId,
    required this.wordKey,
    this.isRequeueAttempt = false,
  });

  final String slotId;
  final String wordKey;
  final bool isRequeueAttempt;
}

class SwipeReviewScreen extends ConsumerStatefulWidget {
  const SwipeReviewScreen({
    super.key,
    this.request,
  });

  final ReviewDeckRequest? request;

  @override
  ConsumerState<SwipeReviewScreen> createState() => _SwipeReviewScreenState();
}

class _SwipeReviewScreenState extends ConsumerState<SwipeReviewScreen> {
  final GlobalKey<_MarshmallowSpringDeckState> _deckKey =
      GlobalKey<_MarshmallowSpringDeckState>();
  late List<_DeckCardSlot> _deck;
  late String _deckTitle;

  final List<UndoEntry> _undoStack = <UndoEntry>[];
  final Set<String> _missedWordKeys = <String>{};
  final Map<String, int> _requeueCountByKey = <String, int>{};
  final Map<String, int> _remainingSlotsByKey = <String, int>{};

  static const int _maxRequeuesPerWord = 2;

  int _initialUniqueCount = 0;
  int _currentIndex = 0;
  int _knownSwipes = 0;
  int _unknownSwipes = 0;
  int _slotCounter = 0;
  bool _isSessionComplete = false;
  bool _isCardFlipped = false;
  bool _didFlipCurrentCard = false;
  DateTime _cardShownAt = DateTime.now();
  bool _showFrontMorphemeHint = false;
  bool _isExampleTranslationVisible = false;
  bool _chineseFront = false;
  String? _softBannerMessage;
  Timer? _toastTimer;

  void _showFloatingToast(String? message) {
    _toastTimer?.cancel();
    if (message == null || message.isEmpty) {
      if (_softBannerMessage != null && mounted) {
        setState(() => _softBannerMessage = null);
      }
      return;
    }
    setState(() => _softBannerMessage = message);
    _toastTimer = Timer(const Duration(milliseconds: 1900), () {
      if (mounted) {
        setState(() => _softBannerMessage = null);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _initDeck(widget.request);
  }

  void _initDeck(ReviewDeckRequest? request) {
    final notifier = ref.read(vocabStoreProvider.notifier);
    final effective = request ?? notifier.buildDailyMixDeck();
    _deckTitle = effective.title;
    _chineseFront = effective.chineseFront;
    _deck = effective.wordKeys
        .map(
          (key) => _DeckCardSlot(
            slotId: '${key}_${_slotCounter++}',
            wordKey: key,
          ),
        )
        .toList();
    _remainingSlotsByKey.clear();
    for (final key in effective.wordKeys) {
      _remainingSlotsByKey[key] = (_remainingSlotsByKey[key] ?? 0) + 1;
    }
    _initialUniqueCount = _remainingSlotsByKey.length;
    _currentIndex = 0;
    _knownSwipes = 0;
    _unknownSwipes = 0;
    _missedWordKeys.clear();
    _requeueCountByKey.clear();
    _undoStack.clear();
    _isSessionComplete = _deck.isEmpty;
    _resetPerCardUiState();
  }

  void _resetPerCardUiState() {
    _isCardFlipped = false;
    _didFlipCurrentCard = false;
    _cardShownAt = DateTime.now();
    _showFrontMorphemeHint = false;
    _isExampleTranslationVisible = false;
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  SwipeDecision _decisionForSwipe({
    required bool swipedRight,
    required bool reverseSwipe,
  }) {
    if (reverseSwipe) {
      return swipedRight ? SwipeDecision.unknown : SwipeDecision.known;
    }
    return swipedRight ? SwipeDecision.known : SwipeDecision.unknown;
  }

  bool _isRightForDecision(
    SwipeDecision decision,
    bool reverseSwipe,
  ) {
    if (reverseSwipe) {
      return decision == SwipeDecision.unknown;
    }
    return decision == SwipeDecision.known;
  }

  void _handleSwipeComplete(bool swipedRight) {
    final previousIndex = _currentIndex;
    if (previousIndex < 0 || previousIndex >= _deck.length) return;

    final settings = ref.read(appSettingsProvider);
    final slot = _deck[previousIndex];
    final decision = _decisionForSwipe(
      swipedRight: swipedRight,
      reverseSwipe: settings.reverseSwipeDirection,
    );

    final elapsed = DateTime.now().difference(_cardShownAt);
    final record = ref.read(vocabStoreProvider.notifier).recordSwipe(
          wordKey: slot.wordKey,
          decision: decision,
          isRequeueAttempt: slot.isRequeueAttempt,
          responseTime: elapsed,
          didFlip: _didFlipCurrentCard,
        );

    int? insertedIndex;
    final currentRequeues = _requeueCountByKey[slot.wordKey] ?? 0;
    if (record.result.shouldRequeueInSession) {
      _missedWordKeys.add(slot.wordKey);
      if (currentRequeues < _maxRequeuesPerWord) {
        final remaining = _deck.length - (previousIndex + 1);
        final offset = RequeuePolicy.computeInsertOffset(remaining);
        insertedIndex = math.min(_deck.length, previousIndex + 1 + offset);
        _deck.insert(
          insertedIndex,
          _DeckCardSlot(
            slotId: '${slot.wordKey}_requeue_${_slotCounter++}',
            wordKey: slot.wordKey,
            isRequeueAttempt: true,
          ),
        );
        _requeueCountByKey[slot.wordKey] = currentRequeues + 1;
      }
    }

    final undoEntry = UndoEntry(
      wordKey: record.undoEntry.wordKey,
      decision: record.undoEntry.decision,
      previousProgress: record.undoEntry.previousProgress,
      isRequeueAttempt: record.undoEntry.isRequeueAttempt,
      wasRequeueInserted: insertedIndex != null,
      requeueInsertedIndex: insertedIndex,
      autoStarredTriggered: record.undoEntry.autoStarredTriggered,
    );
    _undoStack.add(undoEntry);
    if (_undoStack.length > 15) {
      _undoStack.removeAt(0);
    }

    HapticFeedback.lightImpact();

    setState(() {
      final rem = _remainingSlotsByKey[slot.wordKey] ?? 0;
      if (rem > 1) {
        _remainingSlotsByKey[slot.wordKey] = rem - 1;
      } else {
        _remainingSlotsByKey.remove(slot.wordKey);
      }
      if (insertedIndex != null) {
        _remainingSlotsByKey[slot.wordKey] =
            (_remainingSlotsByKey[slot.wordKey] ?? 0) + 1;
      }
      if (decision == SwipeDecision.known) {
        _knownSwipes++;
      } else {
        _unknownSwipes++;
      }
      _resetPerCardUiState();

      final nextIdx = previousIndex + 1;
      if (nextIdx >= _deck.length) {
        _currentIndex = _deck.length;
        _isSessionComplete = true;
      } else {
        _currentIndex = nextIdx;
      }
    });
    _showFloatingToast(record.result.feedbackBannerZh);
  }

  void _handleUndoAction() {
    if (_undoStack.isEmpty || _currentIndex <= 0) return;
    final entry = _undoStack.removeLast();

    ref.read(vocabStoreProvider.notifier).undoSwipe(entry);

    setState(() {
      if (entry.wasRequeueInserted &&
          entry.requeueInsertedIndex != null &&
          entry.requeueInsertedIndex! < _deck.length) {
        _deck.removeAt(entry.requeueInsertedIndex!);
        final rem = _remainingSlotsByKey[entry.wordKey] ?? 0;
        if (rem > 1) {
          _remainingSlotsByKey[entry.wordKey] = rem - 1;
        } else {
          _remainingSlotsByKey.remove(entry.wordKey);
        }
        final prevCount = _requeueCountByKey[entry.wordKey] ?? 0;
        if (prevCount > 1) {
          _requeueCountByKey[entry.wordKey] = prevCount - 1;
        } else {
          _requeueCountByKey.remove(entry.wordKey);
        }
      }
      _remainingSlotsByKey[entry.wordKey] =
          (_remainingSlotsByKey[entry.wordKey] ?? 0) + 1;
      if (entry.decision == SwipeDecision.known && _knownSwipes > 0) {
        _knownSwipes--;
      } else if (entry.decision == SwipeDecision.unknown &&
          _unknownSwipes > 0) {
        _unknownSwipes--;
      }
      _currentIndex = math.max(0, _currentIndex - 1);
      _isSessionComplete = false;
      _softBannerMessage = null;
      _resetPerCardUiState();
    });

    HapticFeedback.selectionClick();
  }

  void _triggerFlip(VocabWord word) {
    HapticFeedback.selectionClick();
    final willBeBack = !_isCardFlipped;
    setState(() {
      _isCardFlipped = willBeBack;
      if (willBeBack) {
        _didFlipCurrentCard = true;
      } else {
        _isExampleTranslationVisible = false;
      }
    });
    if (willBeBack && ref.read(appSettingsProvider).autoSpeakOnFlip) {
      ref.read(pronunciationServiceProvider).speakWord(word);
    }
  }

  void _openMorphemePreviewSheet(WordMorphemeChip chip) {
    final theme = context.marshmallow;
    final store = ref.read(vocabStoreProvider);
    final morpheme = store.morphemeByKey(chip.morphemeKey);
    final familyWords = store.wordsForMorpheme(chip.morphemeKey);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (sheetContext) {
        final chipPalette = switch (chip.type) {
          MorphemeType.prefix => theme.prefix,
          MorphemeType.root => theme.root,
          MorphemeType.suffix => theme.suffix,
        };

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.borderStrong,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: chipPalette.bg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.morpheme),
                      ),
                      child: Text(
                        '${chip.type.labelZh}  ${chip.canonicalForm}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: chipPalette.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        morpheme?.meaningZh ?? chip.meaningZh,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (morpheme?.memoryTip != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    morpheme!.memoryTip!,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  '同家族學測高頻字 (${familyWords.length})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.textTertiary,
                  ),
                ),
                const SizedBox(height: 10),
                ...familyWords.take(4).map(
                      (w) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: <Widget>[
                            Text(
                              w.word,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: theme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                w.zhMeaning,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.brandPrimary,
                      foregroundColor: theme.brandOnPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      context.push(
                        '/morpheme/${Uri.encodeComponent(chip.morphemeKey)}',
                      );
                    },
                    icon: const Icon(LucideIcons.arrowRight, size: 17),
                    iconAlignment: IconAlignment.end,
                    label: const Text(
                      '查看完整字根家族',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final settings = ref.watch(appSettingsProvider);
    final tts = ref.read(pronunciationServiceProvider);

    final activeWord = (!_isSessionComplete &&
            _currentIndex >= 0 &&
            _currentIndex < _deck.length)
        ? store.wordByKey(_deck[_currentIndex].wordKey)
        : null;
    final activeProgress =
        activeWord != null ? store.progressFor(activeWord.wordKey) : null;

    final totalCount = _initialUniqueCount;
    final remainingUnique =
        _isSessionComplete ? 0 : _remainingSlotsByKey.length;
    final completedUnique = math.max(0, totalCount - remainingUnique);
    final displayStep = totalCount == 0
        ? 0
        : (_isSessionComplete
            ? totalCount
            : math.min(completedUnique + 1, totalCount));
    final barProgress = totalCount == 0
        ? 1.0
        : (completedUnique / totalCount).clamp(0.0, 1.0);

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent || _isSessionComplete || activeWord == null) {
          return KeyEventResult.ignored;
        }
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
          _triggerFlip(activeWord);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowRight) {
          _deckKey.currentState?.triggerSwipe(isRight: true);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowLeft) {
          _deckKey.currentState?.triggerSwipe(isRight: false);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.keyZ) {
          _handleUndoAction();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.keyS) {
          tts.speakWord(activeWord);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: theme.isGlass ? Colors.transparent : theme.bgCanvas,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
            // Top Minimalist Progress & Action Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: <Widget>[
                  _RoundIconButton(
                    icon: LucideIcons.x,
                    tooltip: '關閉複習',
                    onTap: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                _deckTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ),
                            Text(
                              '$displayStep / $totalCount',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(
                              end: _isSessionComplete ? 1.0 : barProgress,
                            ),
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            builder: (context, animatedValue, _) {
                              return LinearProgressIndicator(
                                value: animatedValue,
                                minHeight: 8,
                                backgroundColor: theme.bgSurfaceSecondary,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  theme.known.accent,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Semantics(
                    button: true,
                    label: _chineseFront ? '切換為英文封面' : '切換為中文封面',
                    child: SquishyTap(
                      pressedScale: 0.90,
                      onTap: _isSessionComplete
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _chineseFront = !_chineseFront;
                                _isCardFlipped = false;
                                _showFrontMorphemeHint = false;
                              });
                              _showFloatingToast(
                                _chineseFront
                                    ? '已切換為中文封面'
                                    : '已切換為英文封面',
                              );
                            },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _chineseFront
                              ? theme.brandSoftBg
                              : theme.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _chineseFront
                                ? Colors.transparent
                                : theme.borderSubtle,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _chineseFront ? '中' : '英',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _chineseFront
                                ? theme.brandSoftText
                                : theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _RoundIconButton(
                    icon: LucideIcons.undo2,
                    tooltip: '復原上一張',
                    enabled: _undoStack.isNotEmpty && !_isSessionComplete,
                    onTap: _handleUndoAction,
                  ),
                  const SizedBox(width: 6),
                  if (activeWord != null && activeProgress != null) ...<Widget>[
                    Builder(
                      builder: (context) {
                        final inAnyList = ref
                            .watch(wordListsProvider)
                            .any((l) => l.contains(activeWord.wordKey));
                        return Semantics(
                          button: true,
                          label: '加入清單',
                          child: SquishyTap(
                            pressedScale: 0.90,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              showAddToListSheet(
                                context,
                                wordKey: activeWord.wordKey,
                                wordLabel: activeWord.word,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: theme.bgSurface,
                                shape: BoxShape.circle,
                                border: Border.all(color: theme.borderSubtle),
                              ),
                              alignment: Alignment.center,
                              child: MarshmallowBookmarkIcon(
                                filled: inAnyList,
                                size: 19,
                                color: inAnyList
                                    ? theme.brandPrimary
                                    : theme.textSecondary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (activeWord != null && activeProgress != null)
                    Semantics(
                      button: true,
                      label: activeProgress.isStarred ? '移除重點' : '加入重點',
                      child: SquishyTap(
                        pressedScale: 0.90,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(vocabStoreProvider.notifier)
                              .toggleStar(activeWord.wordKey);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: theme.bgSurface,
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.borderSubtle),
                          ),
                          alignment: Alignment.center,
                          child: MarshmallowStarIcon(
                            filled: activeProgress.isStarred,
                            size: 19,
                            color: activeProgress.isStarred
                                ? theme.star.accent
                                : theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Main Swipe Deck or Session Complete View
            Expanded(
              child: _isSessionComplete
                  ? _SessionCompleteView(
                      knownCount: _knownSwipes,
                      unknownCount: _unknownSwipes,
                      missedKeys: _missedWordKeys.toList(),
                      onRetryMissed: () {
                        final retryDeck = ReviewDeckRequest(
                          title: '本輪弱字驗收',
                          deckType: StudyDeckType.customFilter,
                          wordKeys: _missedWordKeys.toList(),
                        );
                        setState(() => _initDeck(retryDeck));
                      },
                      onBackHome: () => context.pop(),
                    )
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 420,
                          maxHeight: 540,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: _MarshmallowSpringDeck(
                        key: _deckKey,
                        currentIndex: _currentIndex,
                        cardCount: _deck.length,
                        onSwiped: _handleSwipeComplete,
                        cardBuilder: (context, index, swipeRatio) {
                          if (index >= _deck.length) {
                            return const SizedBox.shrink();
                          }
                          final slot = _deck[index];
                          final word = store.wordByKey(slot.wordKey);
                          if (word == null) {
                            return const SizedBox.shrink();
                          }
                          final progress = store.progressFor(word.wordKey);
                          final isTopCard = index == _currentIndex;

                          final bool? swipingKnown;
                          final bool? swipingRight;
                          if (swipeRatio.abs() < 0.08) {
                            swipingKnown = null;
                            swipingRight = null;
                          } else {
                            swipingRight = swipeRatio > 0;
                            swipingKnown = settings.reverseSwipeDirection
                                ? !swipingRight
                                : swipingRight;
                          }

                          return RepaintBoundary(
                            child: _FlippableFlashcard(
                              key: ValueKey<String>(slot.slotId),
                            word: word,
                            progress: progress,
                            isRequeueAttempt: slot.isRequeueAttempt,
                            isFlipped: isTopCard && _isCardFlipped,
                            chineseFront: _chineseFront,
                            showFrontHint: isTopCard && _showFrontMorphemeHint,
                            showExampleZh:
                                isTopCard && _isExampleTranslationVisible,
                            phoneticNotation: settings.phoneticNotation,
                            swipeProgress: swipeRatio.abs(),
                            swipingKnown: swipingKnown,
                            swipingRight: swipingRight,
                            onTapCard: () {
                              if (isTopCard) _triggerFlip(word);
                            },
                            onSpeakWord: () => tts.speakWord(word),
                            onSpeakText: (text) => tts.speakText(text),
                            onToggleFrontHint: () {
                              setState(() {
                                _showFrontMorphemeHint =
                                    !_showFrontMorphemeHint;
                              });
                            },
                            onToggleExampleTranslation: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _isExampleTranslationVisible =
                                    !_isExampleTranslationVisible;
                              });
                            },
                            onTapMorpheme: _openMorphemePreviewSheet,
                          ),
                          );
                        },
                      ),
                        ),
                      ),
                    ),
            ),

            // Bottom Accessible Tap Fallback Buttons
            if (!_isSessionComplete)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: Row(
                      children: () {
                        final unknownBtn = Expanded(
                          child: _SwipeActionButton(
                            icon: LucideIcons.rotateCcw,
                            label: '不會・再複習',
                            bgColor: theme.unknown.bg,
                            foregroundColor: theme.unknown.text,
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              _deckKey.currentState?.triggerSwipe(
                                isRight: _isRightForDecision(
                                  SwipeDecision.unknown,
                                  settings.reverseSwipeDirection,
                                ),
                              );
                            },
                          ),
                        );
                        final knownBtn = Expanded(
                          child: _SwipeActionButton(
                            icon: LucideIcons.check,
                            label: '學會了',
                            bgColor: theme.known.bg,
                            foregroundColor: theme.known.text,
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              _deckKey.currentState?.triggerSwipe(
                                isRight: _isRightForDecision(
                                  SwipeDecision.known,
                                  settings.reverseSwipeDirection,
                                ),
                              );
                            },
                          ),
                        );
                        return settings.reverseSwipeDirection
                            ? <Widget>[knownBtn, const SizedBox(width: 14), unknownBtn]
                            : <Widget>[unknownBtn, const SizedBox(width: 14), knownBtn];
                      }(),
                    ),
                  ),
                ),
              ),
          ],
        ),
            // Floating Apple-style Pill Toast (never pushes layout!)
            Positioned(
              top: 62,
              left: 24,
              right: 24,
              child: IgnorePointer(
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _softBannerMessage != null ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: AnimatedSlide(
                      offset: _softBannerMessage != null
                          ? Offset.zero
                          : const Offset(0, -0.25),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: theme.textPrimary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                          boxShadow: theme.navFloatShadow,
                        ),
                        child: Text(
                          _softBannerMessage ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.bgCanvas,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

/// Custom Marshmallow 2D Spring Physics swipe deck.
///
/// Supports free 2D elastic marshmallow pulling (left/right/up/down) with a
/// juicy overshoot [SpringSimulation] snap-back, smooth fly-out opacity fade,
/// and 3-layer stack interpolation matching the HTML prototype 1:1.
class _MarshmallowSpringDeck extends StatefulWidget {
  const _MarshmallowSpringDeck({
    super.key,
    required this.currentIndex,
    required this.cardCount,
    required this.onSwiped,
    required this.cardBuilder,
  });

  final int currentIndex;
  final int cardCount;
  final ValueChanged<bool> onSwiped;
  final Widget Function(BuildContext context, int index, double swipeRatio)
      cardBuilder;

  @override
  State<_MarshmallowSpringDeck> createState() => _MarshmallowSpringDeckState();
}

class _MarshmallowSpringDeckState extends State<_MarshmallowSpringDeck>
    with SingleTickerProviderStateMixin {
  static const double _velocityThreshold = 680.0;

  late final AnimationController _animController;
  double _dragX = 0.0;
  double _dragY = 0.0;
  double _flyOutOpacity = 1.0;
  double? _forcedSwipeRatio;
  bool _isAnimatingOut = false;

  double _startX = 0.0;
  double _startY = 0.0;
  double _targetX = 0.0;
  double _targetY = 0.0;
  bool _isFlyOutMode = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController.unbounded(vsync: this)
      ..addListener(_onTick);
  }

  @override
  void didUpdateWidget(covariant _MarshmallowSpringDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _animController.stop();
      _dragX = 0.0;
      _dragY = 0.0;
      _flyOutOpacity = 1.0;
      _forcedSwipeRatio = null;
      _isAnimatingOut = false;
      _isFlyOutMode = false;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onTick() {
    if (!mounted) return;
    setState(() {
      if (_isFlyOutMode) {
        final rawT = _animController.value.clamp(0.0, 1.0);
        final moveT = const Cubic(0.16, 1.0, 0.3, 1.0).transform(rawT);
        _dragX = lerpDouble(_startX, _targetX, moveT) ?? _targetX;
        _dragY = lerpDouble(_startY, _targetY, moveT) ?? _targetY;
        final fadeT = ((rawT - 0.35) / 0.65).clamp(0.0, 1.0);
        _flyOutOpacity = (1.0 - Curves.easeInOut.transform(fadeT)).clamp(0.0, 1.0);
      } else {
        final t = _animController.value;
        _dragX = _startX * t;
        _dragY = _startY * t;
        _flyOutOpacity = 1.0;
      }
    });
  }

  void triggerSwipe({required bool isRight}) {
    if (_isAnimatingOut || widget.currentIndex >= widget.cardCount) return;
    setState(() {
      _forcedSwipeRatio = isRight ? 0.95 : -0.95;
    });
    _animateFlyOut(isRight: isRight);
  }

  void _animateFlyOut({required bool isRight}) {
    if (_isAnimatingOut) return;
    _isAnimatingOut = true;
    _isFlyOutMode = true;

    final width = MediaQuery.sizeOf(context).width;
    _startX = _dragX;
    _startY = _dragY;
    _targetX = (isRight ? 1 : -1) * math.max(460.0, width * 1.15);
    _targetY = _dragY + 26.0;

    _animController.stop();
    _animController.value = 0.0;
    _animController
        .animateTo(
          1.0,
          duration: const Duration(milliseconds: 390),
          curve: Curves.linear,
        )
        .whenComplete(() {
          if (!mounted) return;
          _isAnimatingOut = false;
          _isFlyOutMode = false;
          _dragX = 0.0;
          _dragY = 0.0;
          _flyOutOpacity = 1.0;
          _forcedSwipeRatio = null;
          widget.onSwiped(isRight);
        });
  }

  void _animateSpringBack() {
    _isFlyOutMode = false;
    _forcedSwipeRatio = null;
    _startX = _dragX;
    _startY = _dragY;

    // Gentle, graceful marshmallow spring on both X and Y axes.
    const spring = SpringDescription(
      mass: 1.0,
      stiffness: 210.0,
      damping: 18.0,
    );
    final simulation = SpringSimulation(spring, 1.0, 0.0, 0.0);
    _animController.stop();
    _animController.animateWith(simulation);
  }

  void _onPanStart(DragStartDetails details) {
    if (_isAnimatingOut) return;
    _animController.stop();
    _forcedSwipeRatio = null;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isAnimatingOut) return;
    setState(() {
      _dragX += details.delta.dx;
      // Elastic vertical marshmallow stretch (up & down bounce!)
      _dragY += details.delta.dy * 0.28;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_isAnimatingOut) return;
    final width = MediaQuery.sizeOf(context).width.clamp(300.0, 420.0);
    final threshold = width * 0.32;
    final vx = details.velocity.pixelsPerSecond.dx;
    if (_dragX.abs() >= threshold ||
        (_dragX.abs() > 42 && vx.abs() >= _velocityThreshold)) {
      final isRight = _dragX.abs() >= threshold ? _dragX > 0 : vx > 0;
      _animateFlyOut(isRight: isRight);
    } else {
      _animateSpringBack();
    }
  }

  void _onPanCancel() {
    if (_isAnimatingOut) return;
    _animateSpringBack();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentIndex >= widget.cardCount) {
      return const SizedBox.shrink();
    }

    final width = MediaQuery.sizeOf(context).width.clamp(300.0, 420.0);
    final liveRatio = (_dragX / (width * 0.36)).clamp(-1.0, 1.0);
    final swipeRatio = _forcedSwipeRatio ?? liveRatio;
    final stackProgress = liveRatio.abs();
    final rotationRad = _isFlyOutMode
        ? (_dragX / 460.0).clamp(-1.0, 1.0) * 0.35
        : (liveRatio * 0.21);

    final visibleIndices = <int>[];
    for (int offset = 2; offset >= 0; offset--) {
      final idx = widget.currentIndex + offset;
      if (idx < widget.cardCount) {
        visibleIndices.add(idx);
      }
    }

    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: visibleIndices.map((index) {
        final depth = index - widget.currentIndex;

        if (depth == 0) {
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onPanCancel: _onPanCancel,
            child: Opacity(
              opacity: _flyOutOpacity,
              child: Transform.translate(
                offset: Offset(_dragX, _dragY),
                child: Transform.rotate(
                  angle: rotationRad,
                  child: widget.cardBuilder(context, index, swipeRatio),
                ),
              ),
            ),
          );
        }

        // Background cards smoothly rise, scale, and brighten as the top card moves.
        final baseScale = depth == 1 ? 0.94 : 0.88;
        final nextScale = depth == 1 ? 1.0 : 0.94;
        final baseOffsetY = depth == 1 ? 14.0 : 26.0;
        final nextOffsetY = depth == 1 ? 0.0 : 14.0;
        final baseOpacity = depth == 1 ? 0.85 : 0.45;
        final nextOpacity = depth == 1 ? 1.0 : 0.85;

        final scale =
            lerpDouble(baseScale, nextScale, stackProgress) ?? baseScale;
        final offsetY =
            lerpDouble(baseOffsetY, nextOffsetY, stackProgress) ?? baseOffsetY;
        final opacity =
            lerpDouble(baseOpacity, nextOpacity, stackProgress) ?? baseOpacity;

        return IgnorePointer(
          child: Transform.translate(
            offset: Offset(0, offsetY),
            child: Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: opacity,
                child: widget.cardBuilder(context, index, 0.0),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _FlippableFlashcard extends StatefulWidget {
  const _FlippableFlashcard({
    super.key,
    required this.word,
    required this.progress,
    required this.isRequeueAttempt,
    required this.isFlipped,
    required this.chineseFront,
    required this.showFrontHint,
    required this.showExampleZh,
    required this.phoneticNotation,
    required this.swipeProgress,
    required this.swipingKnown,
    required this.swipingRight,
    required this.onTapCard,
    required this.onSpeakWord,
    required this.onSpeakText,
    required this.onToggleFrontHint,
    required this.onToggleExampleTranslation,
    required this.onTapMorpheme,
  });

  final VocabWord word;
  final WordProgress progress;
  final bool isRequeueAttempt;
  final bool isFlipped;
  final bool chineseFront;
  final bool showFrontHint;
  final bool showExampleZh;
  final PhoneticNotation phoneticNotation;
  final double swipeProgress;
  final bool? swipingKnown;
  final bool? swipingRight;
  final VoidCallback onTapCard;
  final VoidCallback onSpeakWord;
  final ValueChanged<String> onSpeakText;
  final VoidCallback onToggleFrontHint;
  final VoidCallback onToggleExampleTranslation;
  final ValueChanged<WordMorphemeChip> onTapMorpheme;

  @override
  State<_FlippableFlashcard> createState() => _FlippableFlashcardState();
}

class _FlippableFlashcardState extends State<_FlippableFlashcard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: widget.isFlipped ? 1.0 : 0.0,
    );
    _flipAnimation = CurvedAnimation(
      parent: _flipController,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      reverseCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
    );
  }

  @override
  void didUpdateWidget(covariant _FlippableFlashcard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFlipped != widget.isFlipped) {
      if (widget.isFlipped) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Pre-build both faces once per parent update and isolate inside
    // RepaintBoundary so the 3D flip runs with 0 widget rebuilds per frame
    // and zero stutter at the 90-degree midpoint.
    final frontFace = RepaintBoundary(
      child: _buildShell(
        context,
        child: _CardFrontFace(
          word: widget.word,
          progress: widget.progress,
          isRequeueAttempt: widget.isRequeueAttempt,
          chineseFront: widget.chineseFront,
          showFrontHint: widget.showFrontHint,
          phoneticNotation: widget.phoneticNotation,
          onSpeakWord: widget.onSpeakWord,
          onSpeakText: widget.onSpeakText,
          onToggleFrontHint: widget.onToggleFrontHint,
        ),
      ),
    );
    final backFace = RepaintBoundary(
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..rotateY(math.pi),
        child: _buildShell(
          context,
          child: _CardBackFace(
            word: widget.word,
            phoneticNotation: widget.phoneticNotation,
            showExampleZh: widget.showExampleZh,
            onSpeakWord: widget.onSpeakWord,
            onSpeakText: widget.onSpeakText,
            onToggleExampleTranslation: widget.onToggleExampleTranslation,
            onTapMorpheme: widget.onTapMorpheme,
          ),
        ),
      ),
    );

    return GestureDetector(
      onTap: widget.onTapCard,
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, _) {
          final angle = _flipAnimation.value * math.pi;
          final showBack = angle >= (math.pi / 2);
          final liftScale = 1.0 + 0.025 * math.sin(angle);
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..scaleByDouble(liftScale, liftScale, 1.0, 1.0)
            ..rotateY(angle);

          return Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: IndexedStack(
              index: showBack ? 1 : 0,
              sizing: StackFit.expand,
              children: <Widget>[
                frontFace,
                backFace,
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildShell(BuildContext context, {Key? key, required Widget child}) {
    final theme = context.marshmallow;
    final swipeProgress = widget.swipeProgress;
    final swipingKnown = widget.swipingKnown;
    final swipingRight = widget.swipingRight ?? (swipingKnown ?? true);
    final tintOpacity = (swipeProgress * 0.72).clamp(0.0, 0.72);
    final overlayColor = swipingKnown == null
        ? Colors.transparent
        : (swipingKnown ? theme.known.bg : theme.unknown.bg)
            .withValues(alpha: tintOpacity);

    return Container(
      key: key,
      decoration: BoxDecoration(
        color: theme.isGlass ? null : theme.bgSurface,
        gradient: theme.isGlass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: theme.isDark
                    ? const <Color>[
                        Color(0xFF28292C),
                        Color(0xFF1D1E20),
                      ]
                    : const <Color>[
                        Color(0xFFFFFFFF),
                        Color(0xFFF3F3F2),
                      ],
              )
            : null,
        borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
        border: Border.all(
          color: theme.isDark ? theme.rimHighlightColor : theme.borderSubtle,
        ),
        boxShadow: theme.flashcardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: child,
              ),
            ),
            if (swipingKnown != null && swipeProgress > 0.08)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: overlayColor,
                    padding: const EdgeInsets.all(24),
                    alignment: swipingRight
                        ? Alignment.topLeft
                        : Alignment.topRight,
                    child: Transform.rotate(
                      angle: swipingRight ? -0.21 : 0.21,
                      child: Transform.scale(
                        scale: 0.90 + (0.16 * swipeProgress),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: swipingKnown
                                ? theme.known.surface
                                : theme.unknown.surface,
                            borderRadius:
                                BorderRadius.circular(MarshmallowRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                swipingKnown
                                    ? LucideIcons.check
                                    : LucideIcons.rotateCcw,
                                size: 16,
                                color: swipingKnown
                                    ? (theme.known.badgeText ??
                                        theme.known.text)
                                    : (theme.unknown.badgeText ??
                                        theme.unknown.text),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                swipingKnown ? '學會' : '再複習',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: swipingKnown
                                      ? (theme.known.badgeText ??
                                          theme.known.text)
                                      : (theme.unknown.badgeText ??
                                          theme.unknown.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CardFrontFace extends StatelessWidget {
  const _CardFrontFace({
    required this.word,
    required this.progress,
    required this.isRequeueAttempt,
    required this.chineseFront,
    required this.showFrontHint,
    required this.phoneticNotation,
    required this.onSpeakWord,
    required this.onSpeakText,
    required this.onToggleFrontHint,
  });

  final VocabWord word;
  final WordProgress progress;
  final bool isRequeueAttempt;
  final bool chineseFront;
  final bool showFrontHint;
  final PhoneticNotation phoneticNotation;
  final VoidCallback onSpeakWord;
  final ValueChanged<String> onSpeakText;
  final VoidCallback onToggleFrontHint;

  static String _buildSpellingHint(String rawWord) {
    final trimmed = rawWord.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed.split(RegExp(r'(\s+|-)'));
    final delimiters = RegExp(r'(\s+|-)').allMatches(trimmed).toList();
    final buf = StringBuffer();
    var letterCount = 0;

    for (var i = 0; i < parts.length; i++) {
      final seg = parts[i];
      letterCount += RegExp(r'[A-Za-z]').allMatches(seg).length;
      if (seg.length <= 1) {
        buf.write(seg);
      } else if (seg.length <= 3) {
        buf.write(seg[0]);
        for (var j = 1; j < seg.length; j++) {
          buf.write(' _');
        }
      } else {
        buf.write(seg[0]);
        for (var j = 1; j < seg.length - 1; j++) {
          buf.write(' _');
        }
        buf.write(' ${seg[seg.length - 1]}');
      }
      if (i < delimiters.length) {
        final d = delimiters[i].group(0)!;
        buf.write(d == '-' ? ' - ' : '   ');
      }
    }
    return '${buf.toString()}（$letterCount 字母）';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final levelPalette = theme.levelPalette(word.gsatLevel);
    final phonetic = word.phoneticFor(phoneticNotation);

    return Column(
      children: <Widget>[
        // Top Badges Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: levelPalette.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Text(
                    word.gsatLevel > 0
                        ? 'Lv.${word.gsatLevel}'
                        : (word.appendixCategory?.labelZh ?? '附錄'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: levelPalette.text,
                    ),
                  ),
                ),
                if (word.gsatLevel >= 3 &&
                    word.gsatLevel <= 6 &&
                    word.examQuestions.isNotEmpty) ...<Widget>[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: theme.brandSoftBg,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      word.examQuestions.length >= 2
                          ? '歷屆 ×${word.examQuestions.length}'
                          : '歷屆',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: theme.brandSoftText,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (isRequeueAttempt) ...<Widget>[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: theme.unknown.bg,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          LucideIcons.rotateCcw,
                          size: 12,
                          color: theme.unknown.text,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '本輪重抽',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.unknown.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: switch (progress.status) {
                      WordLearningStatus.learned => theme.known.bg,
                      WordLearningStatus.learning => theme.unknown.bg,
                      WordLearningStatus.newWord => theme.bgSurfaceSecondary,
                    },
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: switch (progress.status) {
                            WordLearningStatus.learned => theme.known.accent,
                            WordLearningStatus.learning => theme.unknown.accent,
                            WordLearningStatus.newWord => theme.textTertiary,
                          },
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        progress.status.labelZh,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: switch (progress.status) {
                            WordLearningStatus.learned => theme.known.text,
                            WordLearningStatus.learning => theme.unknown.text,
                            WordLearningStatus.newWord => theme.textSecondary,
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),

        const Spacer(),

        if (chineseFront) ...<Widget>[
          // Chinese-front Active Recall Mode (ZH -> EN)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              word.zhMeaning,
              textAlign: TextAlign.center,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: word.zhMeaning.length > 26
                    ? 19
                    : (word.zhMeaning.length > 14 ? 22 : 26),
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: word.posTags.take(4).map((tag) {
              final isParenthetical = tag.startsWith('(') && tag.endsWith(')');
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isParenthetical
                      ? Colors.transparent
                      : theme.bgSurfaceSecondary,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  border: Border.all(
                    color: isParenthetical
                        ? theme.borderStrong
                        : theme.borderSubtle,
                  ),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
          const Spacer(),
          if (showFrontHint) ...<Widget>[
            Text(
              _buildSpellingHint(word.word),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: theme.brandSoftText,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Semantics(
                button: true,
                label: '拼字提示',
                child: SquishyTap(
                  pressedScale: 0.90,
                  onTap: onToggleFrontHint,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: showFrontHint
                          ? theme.brandSoftBg
                          : theme.bgSurfaceSecondary,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          LucideIcons.lightbulb,
                          size: 14,
                          color: showFrontHint
                              ? theme.brandSoftText
                              : theme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '提示',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: showFrontHint
                                ? theme.brandSoftText
                                : theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: '發音',
                child: SquishyTap(
                  pressedScale: 0.90,
                  onTap: onSpeakWord,
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: theme.bgSurfaceSecondary,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          LucideIcons.volume2,
                          size: 14,
                          color: theme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '發音',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ] else ...<Widget>[
        // CEEC Headword Display
        _CeecHeadwordDisplay(
          word: word,
          onSpeakText: onSpeakText,
        ),

        const SizedBox(height: 12),

        // Multi-POS Pills (Primary solid, parenthetical dashed/outlined)
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: word.posTags.take(4).map((tag) {
            final isParenthetical = tag.startsWith('(') && tag.endsWith(')');
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isParenthetical
                    ? Colors.transparent
                    : theme.bgSurfaceSecondary,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                border: Border.all(
                  color: isParenthetical
                      ? theme.borderStrong
                      : theme.borderSubtle,
                ),
              ),
              child: Text(
                tag,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
            );
          }).toList(),
        ),

        if (phonetic != null && phonetic.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            phonetic,
            style: TextStyle(
              fontSize: 15,
              color: theme.textTertiary,
              letterSpacing: 0.3,
            ),
          ),
        ],

        const SizedBox(height: 18),

        // Listen Pronunciation Pill (stops card flip propagation)
        _SpeakPillButton(onTap: onSpeakWord),

        const Spacer(),

        // Optional Progressive Morpheme Hint on Front Face
        if (word.morphemes.isNotEmpty) ...<Widget>[
          SquishyTap(
            onTap: onToggleFrontHint,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: theme.bgSurfaceSecondary,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
              child: showFrontHint
                  ? Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runAlignment: WrapAlignment.center,
                      spacing: 6,
                      children: <Widget>[
                        for (int i = 0; i < word.morphemes.length; i++) ...<Widget>[
                          Text(
                            word.morphemes[i].canonicalForm,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: switch (word.morphemes[i].type) {
                                MorphemeType.prefix => theme.prefix.text,
                                MorphemeType.root => theme.root.text,
                                MorphemeType.suffix => theme.suffix.text,
                              },
                            ),
                          ),
                          if (i < word.morphemes.length - 1)
                            Text(
                              '+',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.textTertiary,
                              ),
                            ),
                        ],
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          LucideIcons.puzzle,
                          size: 14,
                          color: theme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '提示',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
        ],
      ],
    );
  }
}

class _CeecHeadwordDisplay extends StatelessWidget {
  const _CeecHeadwordDisplay({
    required this.word,
    required this.onSpeakText,
  });

  final VocabWord word;
  final ValueChanged<String> onSpeakText;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final baseFontSize = word.word.length > 13 ? 28.0 : 36.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          child: word.hasInlinePluralSuffix
              ? RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: baseFontSize,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                      letterSpacing: -0.4,
                    ),
                    children: <InlineSpan>[
                      TextSpan(text: word.word),
                      TextSpan(
                        text: '(s)',
                        style: TextStyle(
                          color: theme.textTertiary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              : Text(
                  word.word,
                  style: TextStyle(
                    fontSize: baseFontSize,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
        ),

        // Derived forms / Variants / Pronoun inflections capsules
        if (word.derivedForms.isNotEmpty ||
            word.variants.isNotEmpty ||
            word.inflections.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              ...word.derivedForms.map(
                (d) => GestureDetector(
                  onTap: () => onSpeakText(d.word),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.bgSurfaceSecondary,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      '${d.word} (${d.pos})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              ...word.variants.take(3).map(
                    (v) => GestureDetector(
                      onTap: () => onSpeakText(v),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.bgSurfaceSecondary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Text(
                          '= $v',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
              if (word.inflections.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.bgSurfaceSecondary,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Text(
                    word.inflections.join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: theme.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CardBackFace extends ConsumerStatefulWidget {
  const _CardBackFace({
    required this.word,
    required this.phoneticNotation,
    required this.showExampleZh,
    required this.onSpeakWord,
    required this.onSpeakText,
    required this.onToggleExampleTranslation,
    required this.onTapMorpheme,
  });

  final VocabWord word;
  final PhoneticNotation phoneticNotation;
  final bool showExampleZh;
  final VoidCallback onSpeakWord;
  final ValueChanged<String> onSpeakText;
  final VoidCallback onToggleExampleTranslation;
  final ValueChanged<WordMorphemeChip> onTapMorpheme;

  @override
  ConsumerState<_CardBackFace> createState() => _CardBackFaceState();
}

class _CardBackFaceState extends ConsumerState<_CardBackFace> {
  late bool _showEnglishDef;

  @override
  void initState() {
    super.initState();
    _showEnglishDef =
        ref.read(appSettingsProvider).englishDefinitionFirst &&
            widget.word.enDefinition != null &&
            widget.word.enDefinition!.isNotEmpty;
  }

  @override
  void didUpdateWidget(covariant _CardBackFace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.wordKey != widget.word.wordKey) {
      _showEnglishDef =
          ref.read(appSettingsProvider).englishDefinitionFirst &&
              widget.word.enDefinition != null &&
              widget.word.enDefinition!.isNotEmpty;
    }
  }

  void _openExamQuizSheet(BuildContext context) {
    final theme = context.marshmallow;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (_) => _PastExamQuizSheet(
        word: widget.word,
        onSpeakText: widget.onSpeakText,
      ),
    );
  }

  /// Highlights occurrences of the target word (and its variants/inflections/derived forms)
  /// inside [sentence] using Marshmallow Lavender (`brandSoftBg` / `brandSoftText`).
  List<InlineSpan> _buildHighlightedExampleSpans(
    BuildContext context,
    String sentence,
  ) {
    final theme = context.marshmallow;
    final targets = widget.word.highlightTargets;
    if (targets.isEmpty) {
      return <InlineSpan>[TextSpan(text: sentence)];
    }

    final pattern = targets.map(RegExp.escape).join('|');
    final regex = RegExp(
      '(?<![A-Za-z])($pattern)(?![A-Za-z])',
      caseSensitive: false,
    );

    final spans = <InlineSpan>[];
    var lastEnd = 0;
    for (final match in regex.allMatches(sentence)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: sentence.substring(lastEnd, match.start)));
      }
      spans.add(
        TextSpan(
          text: sentence.substring(match.start, match.end),
          style: TextStyle(
            backgroundColor: theme.brandSoftBg,
            color: theme.brandSoftText,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < sentence.length) {
      spans.add(TextSpan(text: sentence.substring(lastEnd)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final word = widget.word;
    final phoneticNotation = widget.phoneticNotation;
    final showExampleZh = widget.showExampleZh;
    final onSpeakWord = widget.onSpeakWord;
    final onSpeakText = widget.onSpeakText;
    final onToggleExampleTranslation = widget.onToggleExampleTranslation;
    final onTapMorpheme = widget.onTapMorpheme;
    final levelPalette = theme.levelPalette(word.gsatLevel);
    final phonetic = word.phoneticFor(phoneticNotation);
    final hasEnDef = word.enDefinition != null && word.enDefinition!.isNotEmpty;
    final store = ref.watch(vocabStoreProvider);
    final fallbackChips = word.morphemes.isEmpty
        ? fallbackChipsForWord(store, word)
        : const <WordFallbackChip>[];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(right: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Compact Header: Level + Word + Listen
          Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: levelPalette.bg,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
                child: Text(
                  word.gsatLevel > 0
                      ? 'Lv.${word.gsatLevel}'
                      : (word.appendixCategory?.labelZh ?? '附錄'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: levelPalette.text,
                  ),
                ),
              ),
              if (word.gsatLevel >= 3 &&
                  word.gsatLevel <= 6 &&
                  word.examQuestions.isNotEmpty) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.brandSoftBg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Text(
                    word.examQuestions.length >= 2
                        ? '歷屆 ×${word.examQuestions.length}'
                        : '歷屆',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: theme.brandSoftText,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  word.rawHeadword,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onSpeakWord,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: theme.brandSoftBg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                  child: Icon(
                    LucideIcons.volume2,
                    size: 16,
                    color: theme.brandSoftText,
                  ),
                ),
              ),
            ],
          ),
          if (phonetic != null && phonetic.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              '${word.pos}  $phonetic',
              style: TextStyle(
                fontSize: 13,
                color: theme.textTertiary,
              ),
            ),
          ],

          const SizedBox(height: 14),
          Divider(color: theme.borderSubtle),
          const SizedBox(height: 14),

          // Morpheme Chips (Gracefully hidden if word has no morphemes)
          if (word.morphemes.isNotEmpty) ...<Widget>[
            Row(
              children: <Widget>[
                Icon(
                  LucideIcons.puzzle,
                  size: 14,
                  color: theme.textTertiary,
                ),
                const SizedBox(width: 6),
                Text(
                  '字首字根拆解',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.textTertiary,
                  ),
                ),
                const Spacer(),
                SquishyTap(
                  pressedScale: 0.94,
                  onTap: () => context.push(
                    '/word/${Uri.encodeComponent(word.wordKey)}',
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '階層拆解與查詢',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.brandSoftText,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 13,
                        color: theme.brandSoftText,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: word.morphemes.map((chip) {
                final palette = switch (chip.type) {
                  MorphemeType.prefix => theme.prefix,
                  MorphemeType.root => theme.root,
                  MorphemeType.suffix => theme.suffix,
                };
                return SquishyTap(
                  onTap: () => onTapMorpheme(chip),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: palette.bg,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.morpheme),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          chip.canonicalForm,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: palette.text,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          chip.meaningZh,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ] else if (fallbackChips.isNotEmpty) ...<Widget>[
            Row(
              children: <Widget>[
                Icon(
                  LucideIcons.puzzle,
                  size: 14,
                  color: theme.textTertiary,
                ),
                const SizedBox(width: 6),
                Text(
                  '字首字根拆解',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.textTertiary,
                  ),
                ),
                const Spacer(),
                SquishyTap(
                  pressedScale: 0.94,
                  onTap: () => context.push(
                    '/word/${Uri.encodeComponent(word.wordKey)}',
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '階層拆解與查詢',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.brandSoftText,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 13,
                        color: theme.brandSoftText,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: fallbackChips.map((chip) {
                final palette = switch (chip.role) {
                  DecompRole.prefix => theme.prefix,
                  DecompRole.suffix => theme.suffix,
                  _ => theme.root,
                };
                final key = chip.morphemeKey;
                final meaning = key != null
                    ? store.morphemeByKey(key)?.meaningZh
                    : null;
                final body = Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: palette.bg,
                    borderRadius:
                        BorderRadius.circular(MarshmallowRadii.morpheme),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        chip.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                      if (meaning != null && meaning.isNotEmpty) ...<Widget>[
                        const SizedBox(width: 5),
                        Text(
                          meaning,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.text,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
                return SquishyTap(
                  onTap: () {
                    if (key != null) {
                      context.push('/morpheme/${Uri.encodeComponent(key)}');
                    } else {
                      context.push(
                        '/word/${Uri.encodeComponent(word.wordKey)}',
                      );
                    }
                  },
                  child: body,
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 16),
          ] else ...<Widget>[
            Builder(
              builder: (context) {
                final syllables = splitEnglishSyllables(word.word);
                if (syllables.isEmpty) return const SizedBox.shrink();
                final isSingle = syllables.length == 1;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            LucideIcons.audioLines,
                            size: 14,
                            color: theme.textTertiary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isSingle ? '音節結構（基礎單音節詞）' : '音節拆解',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.textTertiary,
                            ),
                          ),
                          const Spacer(),
                          SquishyTap(
                            pressedScale: 0.94,
                            onTap: () => context.push(
                              '/word/${Uri.encodeComponent(word.wordKey)}',
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  '查詢詳情',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: theme.brandSoftText,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  LucideIcons.chevronRight,
                                  size: 13,
                                  color: theme.brandSoftText,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          for (var i = 0; i < syllables.length; i++) ...<Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: theme.bgSurfaceSecondary,
                                borderRadius: BorderRadius.circular(
                                  MarshmallowRadii.morpheme,
                                ),
                                border: Border.all(color: theme.borderSubtle),
                              ),
                              child: Text(
                                syllables[i],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textPrimary,
                                ),
                              ),
                            ),
                            if (i < syllables.length - 1)
                              Text(
                                '·',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textTertiary,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          // Definition Section: [ 繁中 | 英英 ] toggle pill + tap to switch
          if (hasEnDef) ...<Widget>[
            Row(
              children: <Widget>[
                SizedBox(
                  width: 112,
                  child: MarshmallowSlidingSegmented<bool>(
                    height: 30,
                    padding: const EdgeInsets.all(3),
                    fontSize: 12,
                    activeTextColor: theme.brandSoftText,
                    inactiveTextColor: theme.textSecondary,
                    selectedValue: _showEnglishDef,
                    items: const <({bool value, String label, IconData? icon})>[
                      (value: false, label: '繁中', icon: null),
                      (value: true, label: '英英', icon: null),
                    ],
                    onSelected: (v) => setState(() => _showEnglishDef = v),
                  ),
                ),
                const Spacer(),
                if (_showEnglishDef)
                  GestureDetector(
                    onTap: () => onSpeakText(word.enDefinition!),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        LucideIcons.volume1,
                        size: 16,
                        color: theme.brandSoftText,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          GestureDetector(
            onTap: hasEnDef
                ? () => setState(() => _showEnglishDef = !_showEnglishDef)
                : null,
            child: AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: (_showEnglishDef && hasEnDef)
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: Text(
                word.zhMeaning,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                  height: 1.45,
                ),
              ),
              secondChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    word.enDefinition ?? word.zhMeaning,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: theme.textPrimary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '點擊切換回繁中釋義',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Example Sentence Box:
          // - Target word highlighted in Marshmallow Lavender
          // - Chinese translation hidden by default; tap to smoothly reveal/toggle
          if (word.exampleEn != null && word.exampleEn!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onToggleExampleTranslation,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.bgSurfaceSecondary,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                  border: Border.all(color: theme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: theme.textPrimary,
                                height: 1.55,
                              ),
                              children: _buildHighlightedExampleSpans(
                                context,
                                word.exampleEn!,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => onSpeakText(word.exampleEn!),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              LucideIcons.volume1,
                              size: 16,
                              color: theme.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (word.exampleZh != null &&
                        word.exampleZh!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 220),
                        crossFadeState: showExampleZh
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: Row(
                          children: <Widget>[
                            Icon(
                              LucideIcons.eye,
                              size: 13,
                              color: theme.brandSoftText,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '點擊顯示中文翻譯',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.brandSoftText,
                              ),
                            ),
                          ],
                        ),
                        secondChild: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              word.exampleZh!,
                              style: TextStyle(
                                fontSize: 14,
                                color: theme.textSecondary,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: <Widget>[
                                Icon(
                                  LucideIcons.eyeOff,
                                  size: 12,
                                  color: theme.textTertiary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '點擊隱藏翻譯',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: theme.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          // Root Breakdown Mnemonic
          if (word.rootBreakdown != null &&
              word.rootBreakdown!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    LucideIcons.lightbulb,
                    size: 15,
                    color: theme.star.text,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    word.rootBreakdown!,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Exam Notes
          if (word.notes != null && word.notes!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    LucideIcons.bookmarkCheck,
                    size: 15,
                    color: theme.known.text,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    word.notes!,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Official CEEC GSAT Past Exam Quiz Entry Pill
          if (word.examQuestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => _openExamQuizSheet(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: theme.brandSoftBg,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                  border: Border.all(color: Colors.transparent),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      LucideIcons.fileQuestion,
                      size: 16,
                      color: theme.brandSoftText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        word.examQuestions.length == 1
                            ? '歷屆真題 · ${word.examQuestions.first.shortLabel}'
                            : '歷屆真題 · 共出現 ${word.examQuestions.length} 題',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.brandSoftText,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: theme.brandSoftText,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PastExamQuizSheet extends ConsumerStatefulWidget {
  const _PastExamQuizSheet({
    required this.word,
    required this.onSpeakText,
  });

  final VocabWord word;
  final ValueChanged<String> onSpeakText;

  @override
  ConsumerState<_PastExamQuizSheet> createState() => _PastExamQuizSheetState();
}

class _PastExamQuizSheetState extends ConsumerState<_PastExamQuizSheet> {
  int _selectedIdx = 0;
  String? _pickedLabel;

  VocabWord? _lookupOptionWord(VocabStoreState store, String surface) {
    final clean = surface.trim().toLowerCase();
    if (clean.isEmpty) return null;

    // 1. Exact headword match
    for (final w in store.words) {
      if (w.word.toLowerCase() == clean) return w;
    }

    // 2. Match variants / inflections / derived forms
    for (final w in store.words) {
      if (w.variants.any((v) => v.toLowerCase() == clean) ||
          w.inflections.any((v) => v.toLowerCase() == clean) ||
          w.derivedForms.any((d) => d.word.toLowerCase() == clean)) {
        return w;
      }
    }

    // 3. Simple English lemmatization fallback (-ies, -ied, -es, -s, -ed, -ing)
    final candidates = <String>{};
    if (clean.endsWith('ies') && clean.length > 4) {
      candidates.add('${clean.substring(0, clean.length - 3)}y');
    }
    if (clean.endsWith('ied') && clean.length > 4) {
      candidates.add('${clean.substring(0, clean.length - 3)}y');
    }
    if (clean.endsWith('es') && clean.length > 3) {
      candidates.add(clean.substring(0, clean.length - 2));
      candidates.add(clean.substring(0, clean.length - 1));
    } else if (clean.endsWith('s') && clean.length > 2) {
      candidates.add(clean.substring(0, clean.length - 1));
    }
    if (clean.endsWith('ed') && clean.length > 3) {
      final stem = clean.substring(0, clean.length - 2);
      candidates.add(stem);
      candidates.add(clean.substring(0, clean.length - 1));
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        candidates.add(stem.substring(0, stem.length - 1));
      }
    }
    if (clean.endsWith('ing') && clean.length > 4) {
      final stem = clean.substring(0, clean.length - 3);
      candidates.add(stem);
      candidates.add('${stem}e');
      if (stem.length >= 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        candidates.add(stem.substring(0, stem.length - 1));
      }
    }

    for (final cand in candidates) {
      for (final w in store.words) {
        if (w.word.toLowerCase() == cand) return w;
      }
    }
    return null;
  }

  void _jumpToOptionWord(VocabWord targetWord) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('/word/${Uri.encodeComponent(targetWord.wordKey)}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final store = ref.watch(vocabStoreProvider);
    final questions = widget.word.examQuestions;
    final q = questions[_selectedIdx];
    final answered = _pickedLabel != null;
    final isCorrect = _pickedLabel == q.answerLabel;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.borderStrong,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.brandSoftBg,
                      borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                    child: Text(
                      '${q.examYear} 學年度學測英文 · 第 ${q.questionNo} 題',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: theme.brandSoftText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    q.section,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: theme.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  Builder(
                    builder: (context) {
                      final ep = store.examProgressFor(q.examId);
                      final notifier = ref.read(vocabStoreProvider.notifier);
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          SquishyTap(
                            pressedScale: 0.85,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.toggleExamStar(q.examId);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: MarshmallowStarIcon(
                                filled: ep.isStarred,
                                size: 19,
                                color: ep.isStarred
                                    ? theme.star.accent
                                    : theme.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          SquishyTap(
                            pressedScale: 0.85,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.toggleExamArchive(q.examId);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                ep.isArchived
                                    ? LucideIcons.archiveRestore
                                    : LucideIcons.archive,
                                size: 17,
                                color: ep.isArchived
                                    ? theme.known.text
                                    : theme.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => widget.onSpeakText(
                              q.stemEn.replaceAll('______', 'blank'),
                            ),
                            child: Icon(
                              LucideIcons.volume2,
                              size: 18,
                              color: theme.textSecondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
              if (questions.length > 1) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: List<Widget>.generate(questions.length, (i) {
                    final active = i == _selectedIdx;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _selectedIdx = i;
                        _pickedLabel = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? theme.brandPrimary
                              : theme.bgSurfaceSecondary,
                          borderRadius:
                              BorderRadius.circular(MarshmallowRadii.pill),
                        ),
                        child: Text(
                          questions[i].shortLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? theme.brandOnPrimary
                                : theme.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.bgSurfaceSecondary,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                ),
                child: Text(
                  q.stemEn,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: theme.textPrimary,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...q.options.map((opt) {
                final isPicked = _pickedLabel == opt.label;
                final isRightOpt = opt.label == q.answerLabel;
                final matchedWord =
                    answered ? _lookupOptionWord(store, opt.word) : null;
                Color bg = theme.bgSurface;
                Color textCol = theme.textPrimary;
                IconData? trailingIcon;

                if (answered) {
                  if (isRightOpt) {
                    bg = theme.known.bg;
                    textCol = theme.known.text;
                    trailingIcon = LucideIcons.circleCheck;
                  } else if (isPicked && !isRightOpt) {
                    bg = theme.unknown.bg;
                    textCol = theme.unknown.text;
                    trailingIcon = LucideIcons.circleX;
                  }
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SquishyTap(
                    pressedScale: 0.98,
                    onTap: () {
                      if (!answered) {
                        setState(() => _pickedLabel = opt.label);
                      } else if (matchedWord != null) {
                        _jumpToOptionWord(matchedWord);
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.item),
                        border: Border.all(color: Colors.transparent, width: 1.3),
                      ),
                      child: Row(
                        children: <Widget>[
                          Text(
                            '(${opt.label})',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: textCol,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  opt.word,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: textCol,
                                  ),
                                ),
                                if (answered &&
                                    matchedWord != null &&
                                    matchedWord.zhMeaning.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    matchedWord.zhMeaning,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: (isRightOpt || isPicked)
                                          ? textCol.withValues(alpha: 0.85)
                                          : theme.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (trailingIcon != null) ...<Widget>[
                            const SizedBox(width: 6),
                            Icon(trailingIcon, size: 17, color: textCol),
                          ],
                          if (answered && matchedWord != null) ...<Widget>[
                            const SizedBox(width: 6),
                            Icon(
                              LucideIcons.arrowUpRight,
                              size: 16,
                              color: (isRightOpt || isPicked)
                                  ? textCol.withValues(alpha: 0.85)
                                  : theme.brandSoftText,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if (answered) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '點任一選項可直接前往該單字介紹',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.textTertiary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isCorrect ? theme.known.bg : theme.star.bg,
                    borderRadius: BorderRadius.circular(MarshmallowRadii.item),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        isCorrect
                            ? '答對了！正解：(${q.answerLabel})'
                            : '再看一下喔！正解：(${q.answerLabel})',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isCorrect ? theme.known.text : theme.star.text,
                        ),
                      ),
                      if (q.explanationZh.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          q.explanationZh,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                '試題來源：財團法人大學入學考試中心基金會（僅供非營利個人學習使用）',
                style: TextStyle(
                  fontSize: 11,
                  color: theme.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionCompleteView extends StatelessWidget {
  const _SessionCompleteView({
    required this.knownCount,
    required this.unknownCount,
    required this.missedKeys,
    required this.onRetryMissed,
    required this.onBackHome,
  });

  final int knownCount;
  final int unknownCount;
  final List<String> missedKeys;
  final VoidCallback onRetryMissed;
  final VoidCallback onBackHome;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final total = knownCount + unknownCount;
    final accuracy = total == 0 ? 100 : ((knownCount / total) * 100).round();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.flashcard),
            border: Border.all(color: theme.borderSubtle),
            boxShadow: theme.flashcardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MarshmallowBurst(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: theme.known.bg,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    LucideIcons.award,
                    size: 34,
                    color: theme.known.text,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '本輪複習完成',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '掌握率 $accuracy%・學會 $knownCount 次・再複習 $unknownCount 次',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: theme.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              if (missedKeys.isNotEmpty) ...<Widget>[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.unknown.bg,
                      foregroundColor: theme.unknown.text,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                      ),
                    ),
                    onPressed: onRetryMissed,
                    icon: const Icon(LucideIcons.rotateCcw, size: 17),
                    label: Text(
                      '重練本輪不會的 ${missedKeys.length} 個單字',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.brandPrimary,
                    foregroundColor: theme.brandOnPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                  ),
                  onPressed: onBackHome,
                  child: const Text(
                    '返回',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 280.ms).scale(begin: const Offset(0.96, 0.96)),
      ),
    );
  }
}

class _SwipeActionButton extends StatelessWidget {
  const _SwipeActionButton({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bgColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return SquishyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
          boxShadow: theme.cardShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 18, color: foregroundColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: foregroundColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeakPillButton extends ConsumerWidget {
  const _SpeakPillButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.marshmallow;
    final tts = ref.watch(pronunciationServiceProvider);

    return ValueListenableBuilder<bool>(
      valueListenable: tts.isSpeaking,
      builder: (context, speaking, _) {
        return SquishyTap(
          onTap: onTap,
          pressedScale: 0.92,
          child: AnimatedScale(
            scale: speaking ? 1.07 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: const Cubic(0.34, 1.56, 0.64, 1.0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: theme.brandSoftBg,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                border: Border.all(color: Colors.transparent),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    LucideIcons.volume2,
                    size: 17,
                    color: theme.brandSoftText,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '聆聽發音',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.brandSoftText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final fg = !enabled
        ? theme.textTertiary.withValues(alpha: 0.4)
        : theme.textSecondary;

    return Semantics(
      button: true,
      label: tooltip,
      child: SquishyTap(
        enabled: enabled,
        onTap: enabled ? onTap : null,
        pressedScale: 0.90,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: theme.bgSurface,
            shape: BoxShape.circle,
            border: Border.all(color: theme.borderSubtle),
          ),
          child: Icon(icon, size: 18, color: fg),
        ),
      ),
    );
  }
}
