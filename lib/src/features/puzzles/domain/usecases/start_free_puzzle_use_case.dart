import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class StartFreePuzzleUseCase {
  const StartFreePuzzleUseCase({required this._repository});

  final PuzzlesRepository _repository;

  Future<PuzzleSession> call() => _repository.startFree();
}
