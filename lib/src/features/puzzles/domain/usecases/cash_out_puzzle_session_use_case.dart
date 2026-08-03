import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class CashOutPuzzleSessionUseCase {
  const CashOutPuzzleSessionUseCase({required this._repository});

  final PuzzlesRepository _repository;

  /// Refused by the server below the target — cashing out early would turn a
  /// bet against a target into a bet with no downside.
  Future<PuzzleSession> call(String sessionId) =>
      _repository.cashOut(sessionId);
}
