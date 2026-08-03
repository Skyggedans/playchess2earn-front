import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class GetPuzzleSessionUseCase {
  const GetPuzzleSessionUseCase({required this._repository});

  final PuzzlesRepository _repository;

  Future<PuzzleSession> call(String sessionId) =>
      _repository.getSession(sessionId);
}
