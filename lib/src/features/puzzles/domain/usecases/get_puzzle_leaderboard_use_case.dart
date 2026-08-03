import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class GetPuzzleLeaderboardUseCase {
  const GetPuzzleLeaderboardUseCase({required this._repository});

  final PuzzlesRepository _repository;

  Future<PuzzleLeaderboard> call() => _repository.getLeaderboard();
}
