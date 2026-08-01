import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class GetPuzzleHubUseCase {
  const GetPuzzleHubUseCase({required this._repository});

  final PuzzlesRepository _repository;

  Future<PuzzleHub> call() => _repository.getHub();
}
