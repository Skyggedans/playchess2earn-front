import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

abstract interface class PuzzlesRepository {
  /// The mode catalog. Public — the landing page shows it to guests.
  Future<List<PuzzleModeInfo>> getModes();

  Future<PuzzleLeaderboard> getLeaderboard();

  /// One easy puzzle with its solution, for the marketing page.
  Future<PuzzleDemo> getDemo();

  Future<PuzzleHub> getHub();

  Future<PuzzleStats> getStats();

  /// Opens today's free puzzle.
  Future<PuzzleSession> startFree();

  /// Opens a staked session. The server refuses an unpublished stake, a mode it
  /// has not enabled, and a second live session.
  ///
  /// [tableId] asks for one particular open table — the live card the player
  /// tapped. The server seats them there or refuses with a 409; it never seats
  /// them somewhere else.
  Future<PuzzleSession> startSession({
    required PuzzleMode mode,
    required double stake,
    String? tableId,
  });

  /// Takes the money and stops, once the target is reached.
  Future<PuzzleSession> cashOut(String sessionId);

  /// Re-reads a session — the reconnect path.
  Future<PuzzleSession> getSession(String sessionId);

  /// Submits one solver move. [ply] is echoed back to the server, which asserts
  /// it against its own attempt row so a resend cannot score twice.
  Future<PuzzleMoveResult> submitMove({
    required String sessionId,
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
  });

  /// Asks for the from-square of the next solver move.
  Future<PuzzleHint> requestHint({
    required String sessionId,
    required int ordinal,
  });

  Future<PuzzleSession> leave(String sessionId);
}
