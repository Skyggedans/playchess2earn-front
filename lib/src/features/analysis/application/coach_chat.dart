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

  /// Today's free questions are used.
  quotaExceeded,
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

/// The player's conversation with the coach about [round] of [gameId].
///
/// The server remembers none of it, so the whole of it is sent with each
/// question. It outlives the card for a while — a phone swaps the analysis tab
/// for the chat and back, and the conversation must still be there — and is
/// let go ten minutes after nothing shows it.
@riverpod
class CoachChat extends _$CoachChat {
  static const _keptAway = Duration(minutes: 10);

  @override
  CoachChatState build(String gameId, int round) {
    final link = ref.keepAlive();
    Timer? release;

    ref.onCancel(() => release = Timer(_keptAway, link.close));
    ref.onResume(() => release?.cancel());
    ref.onDispose(() => release?.cancel());

    // Listened, not read at the call: an autoDispose repository with no one
    // listening would be disposed — and its request cancelled — mid-answer.
    ref.listen(askCoachUseCaseProvider(gameId), (_, _) {});

    return const CoachChatState();
  }

  /// Asks [question] in [lang]. True once it is answered; false when it went
  /// unanswered and is no longer in the conversation, for the caller to hand
  /// back to the player to ask again.
  Future<bool> ask(String question, {required String lang}) async {
    final text = question.trim();

    if (text.isEmpty || state.isAsking || state.isOutOfQuestions) return false;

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
        lang: lang,
        question: text,
        history: history,
      ),
    );

    try {
      await for (final event in answer) {
        if (!ref.mounted) return false;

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

            return true;
          case CoachAnswerFailed(:final failure, :final remainingFreeQuestions):
            _giveBack(
              history,
              issue: failure == .refused ? .refused : .failed,
              remaining: remainingFreeQuestions ?? remaining,
            );

            return false;
        }
      }
    } on CoachRejected catch (rejection) {
      if (!ref.mounted) return false;

      final issue = _issueOf(rejection.reason);

      _giveBack(
        history,
        issue: issue,
        remaining: issue == .quotaExceeded ? 0 : remaining,
      );

      return false;
    } on Object {
      if (!ref.mounted) return false;

      _giveBack(history, issue: .failed, remaining: remaining);

      return false;
    }

    if (ref.mounted) _giveBack(history, issue: .failed, remaining: remaining);

    return false;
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
