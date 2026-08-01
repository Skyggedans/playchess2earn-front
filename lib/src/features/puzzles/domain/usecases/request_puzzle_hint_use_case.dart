import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class RequestPuzzleHintUseCase {
  const RequestPuzzleHintUseCase({required this._repository});

  final PuzzlesRepository _repository;

  Future<PuzzleHint> call({
    required String sessionId,
    required int ordinal,
  }) => _repository.requestHint(sessionId: sessionId, ordinal: ordinal);
}
