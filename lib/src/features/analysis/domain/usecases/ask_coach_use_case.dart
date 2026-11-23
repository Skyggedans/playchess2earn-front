import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/coach_repository.dart';

/// Asks the coach within what the server accepts: a question of at most
/// [maxQuestionLength] characters and the last [maxHistoryTurns] turns of the
/// conversation, each cut to [maxTurnLength].
class AskCoachUseCase {
  const AskCoachUseCase({required this._repository});

  static const maxQuestionLength = 1000;
  static const maxTurnLength = 8000;
  static const maxHistoryTurns = 20;

  final CoachRepository _repository;

  Stream<CoachEvent> call(CoachQuestion question) {
    final history = question.history;
    final dropped = history.length > maxHistoryTurns
        ? history.length - maxHistoryTurns
        : 0;

    final recent = history
        .skip(dropped)
        .map(
          (turn) =>
              CoachTurn(role: turn.role, text: _cut(turn.text, maxTurnLength)),
        )
        .toList();

    return _repository.ask(
      CoachQuestion(
        gameId: question.gameId,
        round: question.round,
        ply: question.ply,
        lang: question.lang,
        question: _cut(question.question.trim(), maxQuestionLength),
        history: recent,
      ),
    );
  }

  String _cut(String text, int length) =>
      text.length > length ? text.substring(0, length) : text;
}
