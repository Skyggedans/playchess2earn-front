import 'package:playchess2earn/src/features/puzzles/data/api/puzzles_api.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

class PuzzlesRepositoryImpl implements PuzzlesRepository {
  PuzzlesRepositoryImpl({required this._api});

  final PuzzlesApi _api;

  @override
  Future<List<PuzzleModeInfo>> getModes() async {
    final models = await _api.getModes();

    return puzzleModesToEntities(models);
  }

  @override
  Future<PuzzleLeaderboard> getLeaderboard() async {
    final model = await _api.getLeaderboard();

    return puzzleLeaderboardModelToEntity(model);
  }

  @override
  Future<PuzzleDemo> getDemo() async {
    final model = await _api.getDemo();

    return puzzleDemoModelToEntity(model);
  }

  @override
  Future<PuzzleHub> getHub() async {
    final model = await _api.getHub();

    return puzzleHubModelToEntity(model);
  }

  @override
  Future<PuzzleStats> getStats() async {
    final model = await _api.getStats();

    return puzzleStatsModelToEntity(model);
  }

  @override
  Future<PuzzleSession> startFree() async {
    final model = await _api.startFree();

    return puzzleSessionModelToEntity(model);
  }

  @override
  Future<PuzzleSession> startSession({
    required PuzzleMode mode,
    required double stake,
    String? tableId,
  }) async {
    final model = await _api.startSession(
      PuzzleSessionCreateModel(
        mode: encodePuzzleMode(mode),
        stake: stake,
        tableId: tableId,
      ),
    );

    return puzzleSessionModelToEntity(model);
  }

  @override
  Future<PuzzleSession> cashOut(String sessionId) async {
    final model = await _api.cashOut(sessionId);

    return puzzleSessionModelToEntity(model);
  }

  @override
  Future<PuzzleSession> finish(String sessionId) async {
    final model = await _api.finish(sessionId);

    return puzzleSessionModelToEntity(model);
  }

  @override
  Future<PuzzleSession> getSession(String sessionId) async {
    final model = await _api.getSession(sessionId);

    return puzzleSessionModelToEntity(model);
  }

  @override
  Future<PuzzleMoveResult> submitMove({
    required String sessionId,
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
    PuzzleMoveTelemetry? telemetry,
  }) async {
    final model = await _api.submitMove(
      sessionId,
      PuzzleMoveRequestModel(
        ordinal: ordinal,
        ply: ply,
        uci: uci,
        clientElapsedMs: clientElapsedMs,
        telemetry: telemetry == null
            ? null
            : puzzleMoveTelemetryToModel(telemetry),
      ),
    );

    return puzzleMoveResultModelToEntity(model);
  }

  @override
  Future<PuzzleHint> requestHint({
    required String sessionId,
    required int ordinal,
  }) async {
    final model = await _api.requestHint(
      sessionId,
      PuzzleHintRequestModel(ordinal: ordinal),
    );

    return puzzleHintModelToEntity(model);
  }

  @override
  Future<PuzzleSession> leave(String sessionId) async {
    final model = await _api.leave(sessionId);

    return puzzleSessionModelToEntity(model);
  }
}
