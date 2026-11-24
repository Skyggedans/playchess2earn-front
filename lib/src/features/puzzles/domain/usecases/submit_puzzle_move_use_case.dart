import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class SubmitPuzzleMoveUseCase {
  const SubmitPuzzleMoveUseCase({required this._repository});

  final PuzzlesRepository _repository;

  /// [ply] is echoed to the server, which asserts it against its own attempt
  /// row — that is what makes a resent move a conflict rather than a second
  /// score.
  Future<PuzzleMoveResult> call({
    required String sessionId,
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
    PuzzleMoveTelemetry? telemetry,
  }) => _repository.submitMove(
    sessionId: sessionId,
    ordinal: ordinal,
    ply: ply,
    uci: uci,
    clientElapsedMs: clientElapsedMs,
    telemetry: telemetry,
  );
}
