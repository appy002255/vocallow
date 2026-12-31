import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import '../../data/models/vocab_models.dart';

/// Semantic swipe decision decoupled from physical left/right direction
/// so left-handed reversal in Settings never touches SRS logic.
enum SwipeDecision {
  known,
  unknown,
}

/// Deterministic in-session requeue offset calculator.
/// Formula from docs/03-architecture-and-data.md:
///   K = min(max(3, floor(remainingCards / 3)), 5)
class RequeuePolicy {
  const RequeuePolicy._();

  static int computeInsertOffset(int remainingCards) {
    if (remainingCards <= 0) return 0;
    if (remainingCards < 3) return remainingCards;
    final third = remainingCards ~/ 3;
    return math.min(math.max(3, third), 5);
  }
}

/// Atomic Undo snapshot captured before applying a swipe decision.
@immutable
class UndoEntry {
  const UndoEntry({
    required this.wordKey,
    required this.decision,
    required this.previousProgress,
    required this.isRequeueAttempt,
    required this.wasRequeueInserted,
    this.requeueInsertedIndex,
    this.autoStarredTriggered = false,
  });

  final String wordKey;
  final SwipeDecision decision;
  final WordProgress previousProgress;
  final bool isRequeueAttempt;
  final bool wasRequeueInserted;
  final int? requeueInsertedIndex;
  final bool autoStarredTriggered;
}

/// Result returned after evaluating a swipe through [FsrsService].
@immutable
class SwipeReviewResult {
  const SwipeReviewResult({
    required this.updatedProgress,
    required this.fsrsRating,
    required this.shouldRequeueInSession,
    required this.autoStarredNow,
    this.feedbackBannerZh,
  });

  final WordProgress updatedProgress;
  final int fsrsRating;
  final bool shouldRequeueInSession;
  final bool autoStarredNow;
  final String? feedbackBannerZh;
}

/// Exact wrapper around `dart-fsrs` v2.0.1 tailored for Taiwan GSAT prep.
///
/// Key guarantees:
/// - `learningSteps: const []` and `relearningSteps: const []` so new cards
///   swiped Known graduate straight to Review (+2-3 days), while in-session
///   requeues are governed exclusively by [RequeuePolicy].
/// - `maximumInterval: 90` days for GSAT exam cycles.
/// - `desiredRetention: 0.90` by default.
/// - `fsrs_state == 0` is treated as the App unreviewed sentinel and NEVER
///   passed to `fsrs.State.fromValue(0)`.
class FsrsService {
  FsrsService({
    double desiredRetention = 0.90,
    int maximumInterval = 90,
    bool enableFuzzing = true,
  }) : _scheduler = fsrs.Scheduler(
          desiredRetention: desiredRetention,
          learningSteps: const <Duration>[],
          relearningSteps: const <Duration>[],
          maximumInterval: maximumInterval,
          enableFuzzing: enableFuzzing,
        );

  final fsrs.Scheduler _scheduler;

  /// Stable positive cardId derived from [wordKey].
  int _cardIdFor(String wordKey) => wordKey.hashCode & 0x7fffffff;

  /// Safely deserializes [WordProgress] into a `dart-fsrs` v2.0.1 [fsrs.Card].
  fsrs.Card _toFsrsCard(WordProgress progress, DateTime nowUtc) {
    // Sentinel 0 = never reviewed in FSRS yet -> create fresh Card.
    if (progress.fsrsState == 0 ||
        progress.stability == null ||
        progress.difficulty == null) {
      return fsrs.Card(cardId: _cardIdFor(progress.wordKey));
    }

    final state = switch (progress.fsrsState) {
      1 => fsrs.State.learning,
      2 => fsrs.State.review,
      3 => fsrs.State.relearning,
      _ => fsrs.State.learning,
    };

    return fsrs.Card(
      cardId: _cardIdFor(progress.wordKey),
      state: state,
      step: progress.fsrsStep,
      stability: progress.stability,
      difficulty: progress.difficulty,
      due: (progress.dueAt ?? nowUtc).toUtc(),
      lastReview: progress.lastReviewedAt?.toUtc(),
    );
  }

  /// Processes a binary swipe (`known` -> adaptive Easy/Good/Hard by response
  /// time & flip state, `unknown` -> Rating.again).
  SwipeReviewResult review({
    required WordProgress current,
    required SwipeDecision decision,
    required bool isRequeueAttempt,
    Duration? responseTime,
    bool didFlip = false,
    DateTime? now,
  }) {
    final timestamp = (now ?? DateTime.now()).toUtc();

    // In-session requeue attempt: reinforce short-term recall without pushing
    // long-term FSRS stability or prematurely promoting to `learned`.
    if (isRequeueAttempt) {
      if (decision == SwipeDecision.known) {
        final tomorrow = timestamp.add(const Duration(days: 1));
        final nextDue =
            (current.dueAt != null && current.dueAt!.toUtc().isAfter(tomorrow))
                ? current.dueAt!.toUtc()
                : tomorrow;
        final updated = current.copyWith(
          knownCount: current.knownCount + 1,
          dueAt: nextDue,
          lastReviewedAt: timestamp,
          updatedAt: timestamp,
        );
        return SwipeReviewResult(
          updatedProgress: updated,
          fsrsRating: fsrs.Rating.good.value,
          shouldRequeueInSession: false,
          autoStarredNow: false,
          feedbackBannerZh: '本輪記住了！明天再複習確認一次',
        );
      } else {
        final nextUnknown = current.unknownCount + 1;
        final shouldAutoStar = !current.isStarred && nextUnknown >= 3;
        final updated = current.copyWith(
          status: WordLearningStatus.learning,
          unknownCount: nextUnknown,
          consecutiveKnown: 0,
          isStarred: current.isStarred || shouldAutoStar,
          starredAt: shouldAutoStar ? timestamp : current.starredAt,
          lastReviewedAt: timestamp,
          updatedAt: timestamp,
        );
        return SwipeReviewResult(
          updatedProgress: updated,
          fsrsRating: fsrs.Rating.again.value,
          shouldRequeueInSession: true,
          autoStarredNow: shouldAutoStar,
          feedbackBannerZh: shouldAutoStar ? '這個字卡關 3 次囉，已幫你收進重點' : null,
        );
      }
    }

    // First review in this session -> run dart-fsrs v2.0.1 scheduler.
    final card = _toFsrsCard(current, timestamp);
    final fsrs.Rating rating;
    if (decision == SwipeDecision.unknown) {
      rating = fsrs.Rating.again;
    } else if (responseTime == null) {
      rating = fsrs.Rating.good;
    } else {
      final seconds = responseTime.inMilliseconds / 1000.0;
      final isFirstSeen = current.reps == 0;
      if (seconds < 1.8 && !didFlip && !isFirstSeen) {
        rating = fsrs.Rating.easy;
      } else if (seconds >= 6.0 && seconds <= 15.0) {
        rating = fsrs.Rating.hard;
      } else {
        // 1.8~6s (or flipped to check Chinese), or >15s (distracted/reading example).
        rating = fsrs.Rating.good;
      }
    }

    final result = _scheduler.reviewCard(
      card,
      rating,
      reviewDateTime: timestamp,
    );
    final nextCard = result.card;

    final elapsedDays = current.lastReviewedAt == null
        ? 0
        : math.max(0, timestamp.difference(current.lastReviewedAt!.toUtc()).inDays);
    final scheduledDays =
        math.max(0, nextCard.due.toUtc().difference(timestamp).inDays);

    if (decision == SwipeDecision.known) {
      final updated = current.copyWith(
        status: WordLearningStatus.learned,
        knownCount: current.knownCount + 1,
        consecutiveKnown: current.consecutiveKnown + 1,
        fsrsState: nextCard.state.value,
        fsrsStep: nextCard.step,
        clearFsrsStep: nextCard.step == null,
        stability: nextCard.stability,
        difficulty: nextCard.difficulty,
        elapsedDays: elapsedDays,
        scheduledDays: scheduledDays,
        reps: current.reps + 1,
        dueAt: nextCard.due.toUtc(),
        lastReviewedAt: timestamp,
        learnedAt: current.learnedAt ?? timestamp,
        updatedAt: timestamp,
      );
      return SwipeReviewResult(
        updatedProgress: updated,
        fsrsRating: rating.value,
        shouldRequeueInSession: false,
        autoStarredNow: false,
      );
    } else {
      final wasLearned = current.status == WordLearningStatus.learned;
      final nextUnknown = current.unknownCount + 1;
      final shouldAutoStar = !current.isStarred && nextUnknown >= 3;
      final updated = current.copyWith(
        status: WordLearningStatus.learning,
        isStarred: current.isStarred || shouldAutoStar,
        starredAt: shouldAutoStar ? timestamp : current.starredAt,
        unknownCount: nextUnknown,
        consecutiveKnown: 0,
        fsrsState: nextCard.state.value,
        fsrsStep: nextCard.step,
        clearFsrsStep: nextCard.step == null,
        stability: nextCard.stability,
        difficulty: nextCard.difficulty,
        elapsedDays: elapsedDays,
        scheduledDays: 1,
        reps: current.reps + 1,
        lapses: wasLearned ? current.lapses + 1 : current.lapses,
        dueAt: timestamp.add(const Duration(days: 1)),
        lastReviewedAt: timestamp,
        updatedAt: timestamp,
      );
      return SwipeReviewResult(
        updatedProgress: updated,
        fsrsRating: rating.value,
        shouldRequeueInSession: true,
        autoStarredNow: shouldAutoStar,
        feedbackBannerZh: shouldAutoStar ? '這個字卡關 3 次囉，已幫你收進重點' : null,
      );
    }
  }
}
