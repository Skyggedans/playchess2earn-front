import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class FinishPuzzleSessionUseCase {
  const FinishPuzzleSessionUseCase({required this._repository});

  final PuzzlesRepository _repository;

  /// Finish early: freezes the caller's tournament score where it stands. The
  /// session runs on for the others and pays out when it settles.
  Future<PuzzleSession> call(String sessionId) => _repository.finish(sessionId);
}
