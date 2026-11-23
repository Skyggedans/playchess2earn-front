import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/analysis/application/analysis_unlock.dart';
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

  /// The round's AI analysis is not unlocked (`ANALYSIS_LOCKED`, EG-807).
  locked,

  /// The round's questions are all used (`ANALYSIS_QUESTIONS_EXHAUSTED`).
  questionsExhausted,
}

/// What is left to ask the coach about one round, whichever thread asks: one
/// figure for every thread of it (EG-806).
@immutable
class CoachAllowanceState {
  const CoachAllowanceState({
    this.remaining,
    this.isLocked = false,
    this.isUnlocked = false,
    this.creditBalance = 0,
    this.questionsPerCredit = 10,
  });

  /// What the server last said is left; null until it has said.
  final int? remaining;

  /// Nothing can be asked until a credit is spent on the round: it is not
  /// unlocked, or its questions are all used.
  final bool isLocked;

  /// The round's AI analysis is unlocked (EG-807).
  final bool isUnlocked;

  /// The player's AI analysis credits.
  final int creditBalance;
  final int questionsPerCredit;
}

/// The questions left on [round] of [gameId], read from the player's unlock
/// of it (EG-807): a credit unlocks the round for ten questions, and one more
/// adds ten once they are used.
///
/// Derived from [analysisUnlockControllerProvider], the one source the
/// summary's unlock and every thread share, so a spend anywhere shows
/// everywhere at once; what an answer reports is written back there too.
@riverpod
class CoachAllowance extends _$CoachAllowance {
  @override
  CoachAllowanceState build(String gameId, int round) {
    final view = ref
        .watch(analysisUnlockControllerProvider(gameId, round))
        .value;

    if (view == null) return const CoachAllowanceState();

    final unlock = view.unlock;

    return CoachAllowanceState(
      remaining: unlock.isUnlocked ? unlock.questionsLeft : null,
      isLocked: !unlock.isUnlocked || unlock.areQuestionsExhausted,
      isUnlocked: unlock.isUnlocked,
      creditBalance: unlock.creditBalance,
      questionsPerCredit: unlock.questionsPerCredit,
    );
  }

  AnalysisUnlockController get _unlock =>
      ref.read(analysisUnlockControllerProvider(gameId, round).notifier);

  /// The server said [remaining] are left.
  void report(int? remaining) {
    if (remaining != null) _unlock.reportQuestionsLeft(remaining);
  }

  /// The server refused a question: the round is not unlocked, or
  /// [isExhausted], its questions are all used.
  void lock({required bool isExhausted}) =>
      isExhausted ? _unlock.reportQuestionsLeft(0) : _unlock.reportLocked();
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

  /// What the server last said is left of the round's questions (EG-807);
  /// null until it has said.
  final int? remainingFreeQuestions;

  /// Why the last question went unanswered; null once one is.
  final CoachIssue? issue;

  bool get isAsking => answer != null;

  /// The round needs a credit before this thread can ask again. Whether one
  /// was spent since is the shared [CoachAllowance]'s to say.
  bool get isOutOfQuestions => issue == .locked || issue == .questionsExhausted;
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
    // Kept while any thread of the round is: the figure is theirs.
    ref.listen(coachAllowanceProvider(gameId, round), (_, _) {});

    return const CoachChatState();
  }

  /// Asks [question] in [lang]. True once it is answered; false when it went
  /// unanswered and is no longer in the conversation, for the caller to hand
  /// back to the player to ask again.
  Future<bool> ask(String question, {required String lang}) async {
    final text = question.trim();

    final allowance = ref.read(coachAllowanceProvider(gameId, round).notifier);

    if (text.isEmpty ||
        state.isAsking ||
        ref.read(coachAllowanceProvider(gameId, round)).isLocked) {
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
          remaining: issue == .questionsExhausted ? 0 : remaining,
        );

        if (issue == .locked || issue == .questionsExhausted) {
          allowance.lock(isExhausted: issue == .questionsExhausted);
        }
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
    .locked => .locked,
    .questionsExhausted => .questionsExhausted,
    .invalid || .unknown => .failed,
  };
}
