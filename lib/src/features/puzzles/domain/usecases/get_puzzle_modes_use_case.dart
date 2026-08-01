import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class GetPuzzleModesUseCase {
  const GetPuzzleModesUseCase({required this._repository});

  final PuzzlesRepository _repository;

  Future<List<PuzzleModeInfo>> call() => _repository.getModes();
}
