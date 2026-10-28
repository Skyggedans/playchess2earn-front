import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class StartPuzzleSessionUseCase {
  const StartPuzzleSessionUseCase({required this._repository});

  final PuzzlesRepository _repository;

  Future<PuzzleSession> call({
    required PuzzleMode mode,
    required double stake,
    String? tableId,
  }) => _repository.startSession(mode: mode, stake: stake, tableId: tableId);
}
