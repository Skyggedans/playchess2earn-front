import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/analysis/application/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/application/coach_chat.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/coach_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/ask_coach_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// A coach whose every answer the test writes by hand, one event at a time.
class _FakeCoach implements CoachRepository {
  final List<CoachQuestion> questions = [];
  StreamController<CoachEvent>? _answer;

  @override
  Stream<CoachEvent> ask(CoachQuestion question) {
    questions.add(question);

    final answer = StreamController<CoachEvent>();

    _answer = answer;

    return answer.stream;
  }

  void write(CoachEvent event) => _answer!.add(event);

  void reject(CoachRejectionReason reason) {
    _answer!.addError(CoachRejected(reason));
    unawaited(_answer!.close());
  }

  void end() => unawaited(_answer!.close());
}

/// The round unlocked with ten questions, as the server holds it (EG-807).
class _UnlockedRound implements AnalysisRepository {
  @override
  Future<AnalysisUnlock> getUnlock(String gameId, int round) async =>
      const AnalysisUnlock(
        isUnlocked: true,
        questionsLeft: 10,
        creditBalance: 1,
        questionsPerCredit: 10,
      );

  @override
  Future<AnalysisUnlock> unlock(String gameId, int round) =>
      getUnlock(gameId, round);

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) =>
      throw UnimplementedError();

  @override
  Future<GameNarrative> getNarrative(String gameId, int round, String lang) =>
      throw UnimplementedError();
}

({ProviderContainer container, _FakeCoach coach}) _setUp() {
  final coach = _FakeCoach();

  final container = ProviderContainer(
    overrides: [
      coachRepositoryProvider('g1').overrideWithValue(coach),
      analysisRepositoryProvider('g1').overrideWithValue(_UnlockedRound()),
      currentUserProvider.overrideWith(
        (ref) async => const User(id: 1, nickname: 'me'),
      ),
    ],
  );

  addTearDown(container.dispose);

  // Watched, as the card does: an unwatched autoDispose provider would be gone
  // between two reads.
  container.listen(coachChatProvider('g1', 1), (_, _) {});

  return (container: container, coach: coach);
}

/// The conversation with the coach: the history goes with each question, the
/// answer grows as it streams, and an unanswered question is taken back
/// (EG-795).
void main() {
  test('the answer grows as it streams and joins the conversation when '
      'done', () async {
    final (:container, :coach) = _setUp();
    final chat = container.read(coachChatProvider('g1', 1).notifier);

    final asked = chat.ask('  Where did I lose? ', lang: 'en');

    await Future<void>.delayed(Duration.zero);

    expect(container.read(coachChatProvider('g1', 1)).isAsking, isTrue);
    expect(container.read(coachChatProvider('g1', 1)).turns, const [
      CoachTurn(role: .user, text: 'Where did I lose?'),
    ]);

    coach.write(const CoachDelta(text: 'On move 9, '));
    await Future<void>.delayed(Duration.zero);

    expect(container.read(coachChatProvider('g1', 1)).answer, 'On move 9, ');

    coach.write(const CoachDelta(text: 'Kxd7 lost the queen.'));
    await Future<void>.delayed(Duration.zero);

    expect(
      container.read(coachChatProvider('g1', 1)).answer,
      'On move 9, Kxd7 lost the queen.',
    );

    coach.write(const CoachDone(remainingFreeQuestions: 1));

    expect(await asked, isTrue);

    final state = container.read(coachChatProvider('g1', 1));

    expect(state.isAsking, isFalse);
    expect(state.remainingFreeQuestions, 1);
    expect(state.turns, const [
      CoachTurn(role: .user, text: 'Where did I lose?'),
      CoachTurn(role: .assistant, text: 'On move 9, Kxd7 lost the queen.'),
    ]);
    expect(coach.questions.single.question, 'Where did I lose?');
    expect(coach.questions.single.round, 1);
    expect(coach.questions.single.lang, 'en');
    expect(coach.questions.single.history, isEmpty);
  });

  test('the next question carries the conversation before it, oldest '
      'first', () async {
    final (:container, :coach) = _setUp();
    final chat = container.read(coachChatProvider('g1', 1).notifier);

    final first = chat.ask('Where did I lose?', lang: 'en');

    await Future<void>.delayed(Duration.zero);
    coach.write(const CoachDelta(text: 'Move 9.'));
    coach.write(const CoachDone(remainingFreeQuestions: 1));
    await first;

    unawaited(chat.ask('Why?', lang: 'en'));
    await Future<void>.delayed(Duration.zero);

    expect(coach.questions.last.history, const [
      CoachTurn(role: .user, text: 'Where did I lose?'),
      CoachTurn(role: .assistant, text: 'Move 9.'),
    ]);
  });

  test('an error event throws away the text shown so far and takes the '
      'question back', () async {
    final (:container, :coach) = _setUp();
    final chat = container.read(coachChatProvider('g1', 1).notifier);

    final asked = chat.ask('Tell me a joke', lang: 'en');

    await Future<void>.delayed(Duration.zero);
    coach.write(const CoachDelta(text: 'Sure, '));
    coach.write(
      const CoachAnswerFailed(failure: .refused, remainingFreeQuestions: 2),
    );

    expect(await asked, isFalse);

    final state = container.read(coachChatProvider('g1', 1));

    expect(state.turns, isEmpty);
    expect(state.answer, isNull);
    expect(state.issue, CoachIssue.refused);
    expect(state.remainingFreeQuestions, 2);
  });

  test('a stream that ends with no done is a failed answer', () async {
    final (:container, :coach) = _setUp();
    final chat = container.read(coachChatProvider('g1', 1).notifier);

    final asked = chat.ask('Why?', lang: 'en');

    await Future<void>.delayed(Duration.zero);
    coach.write(const CoachDelta(text: 'Bec'));
    coach.end();

    expect(await asked, isFalse);
    expect(container.read(coachChatProvider('g1', 1)).issue, CoachIssue.failed);
    expect(container.read(coachChatProvider('g1', 1)).turns, isEmpty);
  });

  test('a refusal before the answer names why, and a locked or used-up '
      'round stops further questions', () async {
    final (:container, :coach) = _setUp();
    final chat = container.read(coachChatProvider('g1', 1).notifier);

    for (final (reason, issue) in const [
      (CoachRejectionReason.unavailable, CoachIssue.unavailable),
      (CoachRejectionReason.analysisNotReady, CoachIssue.analysisNotReady),
      (CoachRejectionReason.gameNotFinished, CoachIssue.gameNotFinished),
      (CoachRejectionReason.signedOut, CoachIssue.signedOut),
      (CoachRejectionReason.invalid, CoachIssue.failed),
      (CoachRejectionReason.questionsExhausted, CoachIssue.questionsExhausted),
    ]) {
      final asked = chat.ask('Why?', lang: 'en');

      await Future<void>.delayed(Duration.zero);
      coach.reject(reason);

      expect(await asked, isFalse, reason: '$reason');
      expect(
        container.read(coachChatProvider('g1', 1)).issue,
        issue,
        reason: '$reason',
      );
    }

    final state = container.read(coachChatProvider('g1', 1));

    expect(state.remainingFreeQuestions, 0);
    expect(state.isOutOfQuestions, isTrue);
    expect(await chat.ask('One more?', lang: 'en'), isFalse);
    expect(coach.questions, hasLength(6));
  });

  test('the round\'s last question answered leaves none to ask', () async {
    final (:container, :coach) = _setUp();
    final chat = container.read(coachChatProvider('g1', 1).notifier);

    await container.read(analysisUnlockControllerProvider('g1', 1).future);

    final asked = chat.ask('Why?', lang: 'en');

    await Future<void>.delayed(Duration.zero);
    coach.write(const CoachDone(remainingFreeQuestions: 0));
    await asked;

    expect(container.read(coachAllowanceProvider('g1', 1)).isLocked, isTrue);
    expect(await chat.ask('One more?', lang: 'en'), isFalse);
  });

  test('a question about a move goes with its ply, and each move keeps a '
      'conversation of its own beside the game\'s', () async {
    final (:container, :coach) = _setUp();

    container.listen(coachChatProvider('g1', 1, ply: 4), (_, _) {});

    final game = container.read(coachChatProvider('g1', 1).notifier);
    final move = container.read(coachChatProvider('g1', 1, ply: 4).notifier);

    final first = game.ask('Who was better?', lang: 'en');

    await Future<void>.delayed(Duration.zero);
    coach.write(const CoachDelta(text: 'White.'));
    coach.write(const CoachDone(remainingFreeQuestions: 1));
    await first;

    unawaited(move.ask('Why is this a mistake?', lang: 'en'));
    await Future<void>.delayed(Duration.zero);

    expect(coach.questions.first.ply, isNull);
    expect(coach.questions.last.ply, 4);
    expect(coach.questions.last.round, 1);
    expect(coach.questions.last.history, isEmpty);
    expect(container.read(coachChatProvider('g1', 1)).turns, hasLength(2));
  });

  test('what is left is one figure for the round, read from its unlock, and '
      'used up in one thread it locks them all', () async {
    final (:container, :coach) = _setUp();

    await container.read(analysisUnlockControllerProvider('g1', 1).future);

    expect(container.read(coachAllowanceProvider('g1', 1)).remaining, 10);

    container.listen(coachChatProvider('g1', 1, ply: 4), (_, _) {});

    final game = container.read(coachChatProvider('g1', 1).notifier);
    final move = container.read(coachChatProvider('g1', 1, ply: 4).notifier);

    final first = game.ask('Who was better?', lang: 'en');

    await Future<void>.delayed(Duration.zero);
    coach.write(const CoachDone(remainingFreeQuestions: 1));
    await first;

    expect(container.read(coachAllowanceProvider('g1', 1)).remaining, 1);
    expect(container.read(coachAllowanceProvider('g1', 1)).isLocked, isFalse);

    final second = move.ask('Why?', lang: 'en');

    await Future<void>.delayed(Duration.zero);
    coach.reject(.questionsExhausted);
    await second;

    expect(container.read(coachAllowanceProvider('g1', 1)).remaining, 0);
    expect(container.read(coachAllowanceProvider('g1', 1)).isLocked, isTrue);
    expect(await game.ask('One more?', lang: 'en'), isFalse);
    expect(coach.questions, hasLength(2));
  });

  test('the use case sends the last twenty turns, each within the server\'s '
      'limits', () async {
    final coach = _FakeCoach();
    final askCoach = AskCoachUseCase(repository: coach);

    final history = List.generate(
      25,
      (i) => CoachTurn(
        role: i.isEven ? .user : .assistant,
        text: i == 24 ? 'x' * 9000 : 'turn $i',
      ),
    );

    unawaited(
      askCoach(
        CoachQuestion(gameId: 'g1', question: 'y' * 1200, history: history),
      ).drain<void>(),
    );

    final sent = coach.questions.single;

    expect(sent.question, hasLength(AskCoachUseCase.maxQuestionLength));
    expect(sent.history, hasLength(AskCoachUseCase.maxHistoryTurns));
    expect(sent.history.first.text, 'turn 5');
    expect(sent.history.last.text, hasLength(AskCoachUseCase.maxTurnLength));
  });
}
