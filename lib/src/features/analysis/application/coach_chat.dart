import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'coach_chat.g.dart';

/// What stands between the player and the coach's next answer.
enum CoachIssue {
  /// The coach would not answer that question (`COACH_REFUSED`).
  refused,

  /// The answer broke off, or never came (`COACH_FAILED`, a network error).
  failed,
  signedOut,
  notFound,
  gameNotFinished,
  analysisNotReady,
  unavailable,

  /// No questions are left to ask (`COACH_QUOTA_EXCEEDED`).
  quotaExceeded,
}

/// What is left to ask the coach about one game, whichever thread asks: one
/// figure for every thread of the game (EG-806).
@immutable
class CoachAllowanceState {
  const CoachAllowanceState({this.remaining, this.isLocked = false});

  /// What the server last said is left; null until it has said.
  final int? remaining;

  /// Nothing can be asked until more questions are given.
  final bool isLocked;
}

/// The questions left on [gameId], as the threads about it last heard.
///
/// Today the server counts free questions a day; a game's review is to be
/// bought per game instead (EG-807). Either way it is one figure the threads
/// share, read in one place on screen.
@riverpod
class CoachAllowance extends _$CoachAllowance {
  @override
  CoachAllowanceState build(String gameId) => const CoachAllowanceState();

  /// The server said [remaining] are left.
  void report(int? remaining) => state = CoachAllowanceState(
    remaining: remaining ?? state.remaining,
    isLocked: remaining == 0,
  );

  /// The server refused a question as over the allowance.
  void lock() =>
      state = const CoachAllowanceState(remaining: 0, isLocked: true);
}

/// The conversation with the coach about one round.
@immutable
class CoachChatState {
  const CoachChatState({
    this.turns = const [],
    this.answer,
    this.remainingFreeQuestions,
    this.issue,
  });

  /// Everything said so far, oldest first — the player's question in flight
  /// included, the answer to it not.
  final List<CoachTurn> turns;

  /// The answer as far as it has arrived, while one is being written; null
  /// otherwise.
  final String? answer;

  /// What the server last said is left of today's free questions; null until
  /// it has said.
  final int? remainingFreeQuestions;

  /// Why the last question went unanswered; null once one is.
  final CoachIssue? issue;

  bool get isAsking => answer != null;

  /// No question can be asked until the free ones come back.
  bool get isOutOfQuestions =>
      issue == .quotaExceeded || remainingFreeQuestions == 0;
}

/// The player's conversation with the coach about [round] of [gameId] —
/// about the whole of it, or about the move at [ply] alone, each a thread of
/// its own (EG-806).
///
/// The server remembers none of it, so the whole of it is sent with each
/// question. It outlives the card for a while — a phone swaps the analysis tab
/// for the chat and back, and the conversation must still be there — and is
/// let go ten minutes after nothing shows it.
@riverpod
class CoachChat extends _$CoachChat {
  static const _keptAway = Duration(minutes: 10);

  /// The answer being read, let go if the conversation is.
  StreamSubscription<CoachEvent>? _answer;

  @override
  CoachChatState build(String gameId, int round, {int? ply}) {
    final link = ref.keepAlive();
    Timer? release;

    ref.onCancel(() => release = Timer(_keptAway, link.close));
    ref.onResume(() => release?.cancel());
    ref.onDispose(() {
      release?.cancel();
      _answer?.cancel();
    });

    // Listened, not read at the call: an autoDispose repository with no one
    // listening would be disposed — and its request cancelled — mid-answer.
    ref.listen(askCoachUseCaseProvider(gameId), (_, _) {});
    // Kept while any thread of the game is: the figure is theirs.
    ref.listen(coachAllowanceProvider(gameId), (_, _) {});

    return const CoachChatState();
  }

  /// Asks [question] in [lang]. True once it is answered; false when it went
  /// unanswered and is no longer in the conversation, for the caller to hand
  /// back to the player to ask again.
  Future<bool> ask(String question, {required String lang}) async {
    final text = question.trim();

    final allowance = ref.read(coachAllowanceProvider(gameId).notifier);

    if (text.isEmpty ||
        state.isAsking ||
        state.isOutOfQuestions ||
        ref.read(coachAllowanceProvider(gameId)).isLocked) {
      return false;
    }

    final history = state.turns;
    final remaining = state.remainingFreeQuestions;

    state = CoachChatState(
      turns: [
        ...history,
        CoachTurn(role: .user, text: text),
      ],
      answer: '',
      remainingFreeQuestions: remaining,
    );

    final askCoach = ref.read(askCoachUseCaseProvider(gameId));

    final answer = askCoach(
      CoachQuestion(
        gameId: gameId,
        round: round,
        ply: ply,
        lang: lang,
        question: text,
        history: history,
      ),
    );

    final settled = Completer<bool>();
    late final StreamSubscription<CoachEvent> subscription;

    // Listened rather than `await for`: an answer is over at its done or
    // error, and the subscription is let go then without waiting on the
    // cancel — the caller hears the outcome the moment it is known.
    void settle({required bool isAnswered}) {
      if (settled.isCompleted) return;

      settled.complete(isAnswered);
      unawaited(subscription.cancel());
      _answer = null;
    }

    void onEvent(CoachEvent event) {
      if (!ref.mounted) return settle(isAnswered: false);

      switch (event) {
        case CoachDelta(text: final delta):
          state = CoachChatState(
            turns: state.turns,
            answer: '${state.answer ?? ''}$delta',
            remainingFreeQuestions: remaining,
          );
        case CoachDone(:final remainingFreeQuestions):
          state = CoachChatState(
            turns: [
              ...state.turns,
              CoachTurn(role: .assistant, text: state.answer ?? ''),
            ],
            remainingFreeQuestions: remainingFreeQuestions ?? remaining,
          );
          allowance.report(remainingFreeQuestions);

          settle(isAnswered: true);
        case CoachAnswerFailed(:final failure, :final remainingFreeQuestions):
          _giveBack(
            history,
            issue: failure == .refused ? .refused : .failed,
            remaining: remainingFreeQuestions ?? remaining,
          );
          allowance.report(remainingFreeQuestions);

          settle(isAnswered: false);
      }
    }

    void onError(Object error) {
      if (ref.mounted) {
        final issue = error is CoachRejected
            ? _issueOf(error.reason)
            : CoachIssue.failed;

        _giveBack(
          history,
          issue: issue,
          remaining: issue == .quotaExceeded ? 0 : remaining,
        );

        if (issue == .quotaExceeded) allowance.lock();
      }

      settle(isAnswered: false);
    }

    void onDone() {
      if (ref.mounted && !settled.isCompleted) {
        _giveBack(history, issue: .failed, remaining: remaining);
      }

      settle(isAnswered: false);
    }

    subscription = answer.listen(onEvent, onError: onError, onDone: onDone);
    _answer = subscription;

    return settled.future;
  }

  /// The question is taken back out of the conversation: it was not answered,
  /// and the server did not count it.
  void _giveBack(
    List<CoachTurn> history, {
    required CoachIssue issue,
    required int? remaining,
  }) => state = CoachChatState(
    turns: history,
    remainingFreeQuestions: remaining,
    issue: issue,
  );

  CoachIssue _issueOf(CoachRejectionReason reason) => switch (reason) {
    .signedOut => .signedOut,
    .notFound => .notFound,
    .gameNotFinished => .gameNotFinished,
    .analysisNotReady => .analysisNotReady,
    .unavailable => .unavailable,
    .quotaExceeded => .quotaExceeded,
    .invalid || .unknown => .failed,
  };
}
