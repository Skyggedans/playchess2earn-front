import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'puzzle_session_controller.g.dart';

/// What the solve screen shows on top of the session itself.
///
/// Everything scoreable lives on [session] and comes from the server; these are
/// only the transient bits of feedback that have no meaning once the next move
/// is made.
class PuzzleSolveState {
  const PuzzleSolveState({
    required this.session,
    this.lastResult,
    this.hintSquare,
    this.isSubmitting = false,
  });

  final PuzzleSession session;

  /// The verdict on the most recent move, or null before the first one.
  final PuzzleMoveResult? lastResult;

  /// The from-square the player asked for, cleared when the puzzle changes.
  final String? hintSquare;

  final bool isSubmitting;

  PuzzleServe? get current => session.current;

  bool get isWrong => lastResult != null && !lastResult!.isCorrect;

  bool get isSolved => lastResult?.isSolved ?? false;

  PuzzleSolveState copyWith({
    PuzzleSession? session,
    PuzzleMoveResult? lastResult,
    String? hintSquare,
    bool? isSubmitting,
    bool clearLastResult = false,
    bool clearHint = false,
  }) => PuzzleSolveState(
    session: session ?? this.session,
    lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
    hintSquare: clearHint ? null : (hintSquare ?? this.hintSquare),
    isSubmitting: isSubmitting ?? this.isSubmitting,
  );
}

/// Drives one solving session.
///
/// The board is rendered from the server's position and every counter comes off
/// the server's response — the controller keeps no score of its own. That is
/// deliberate: this is a money feature, and a client that could compute a score
/// is a client that could assert one.
@riverpod
class PuzzleSessionController extends _$PuzzleSessionController {
  @override
  Future<PuzzleSolveState> build(String sessionId) async {
    final session = await ref
        .read(getPuzzleSessionUseCaseProvider)
        .call(sessionId);

    // A matched field also has a shared scoreboard: opponents' scores, seats
    // filling, the start stamp. It never carries a position, so folding it in
    // cannot leak the puzzle being raced.
    if (session.mode.isMatched) {
      _listenToScoreboard(sessionId);
    }

    return PuzzleSolveState(session: session);
  }

  void _listenToScoreboard(String sessionId) {
    final subscription = ref
        .read(puzzleSessionRealtimeProvider(sessionId))
        .watchSession()
        .listen(_applyScoreboard);

    ref.onDispose(subscription.cancel);
  }

  /// Folds a broadcast into the session on screen.
  ///
  /// Only the shared parts are taken — status, clock, and the other players'
  /// numbers. The viewer's own current puzzle stays whatever their last REST
  /// response said, because the broadcast has no position in it.
  void _applyScoreboard(PuzzleSessionStompModel update) {
    final current = state.value;

    if (current == null) return;

    final live = puzzleStompModelToSession(update, current.session);

    state = AsyncData(current.copyWith(session: live));
  }

  /// Submits a move and folds the server's verdict back into the state.
  ///
  /// A rejected move leaves [PuzzleSolveState.session] untouched, so the board
  /// re-renders the position it already had and the piece snaps back.
  Future<void> submitMove(String uci) async {
    final current = state.value;

    if (current == null || current.isSubmitting) return;

    final serve = current.current;

    if (serve == null) return;

    state = AsyncData(current.copyWith(isSubmitting: true));

    try {
      final result = await ref
          .read(submitPuzzleMoveUseCaseProvider)
          .call(
            sessionId: current.session.id,
            ordinal: serve.ordinal,
            ply: serve.ply,
            uci: uci,
            clientElapsedMs: DateTime.now()
                .difference(serve.servedAt)
                .inMilliseconds,
          );

      state = AsyncData(
        current.copyWith(
          session: _applyResult(current.session, result, serve),
          lastResult: result,
          isSubmitting: false,
          clearHint: result.isCorrect,
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  /// Asks for the from-square. Free, but the server halves the puzzle's points
  /// and drops its rating credit.
  Future<void> requestHint() async {
    final current = state.value;
    final serve = current?.current;

    if (current == null || serve == null) return;

    final hint = await ref
        .read(requestPuzzleHintUseCaseProvider)
        .call(sessionId: current.session.id, ordinal: serve.ordinal);

    state = AsyncData(current.copyWith(hintSquare: hint.fromSquare));
  }

  Future<void> leave() async {
    final current = state.value;

    if (current == null) return;

    final session = await ref
        .read(leavePuzzleSessionUseCaseProvider)
        .call(current.session.id);

    state = AsyncData(current.copyWith(session: session, clearHint: true));
  }

  /// Folds a move result into the session the screen renders.
  ///
  /// The server sends back the whole session only when the move ended it;
  /// otherwise it sends the position and the counters, and the current puzzle is
  /// either advanced in place or replaced by the next one.
  PuzzleSession _applyResult(
    PuzzleSession session,
    PuzzleMoveResult result,
    PuzzleServe serve,
  ) {
    final finished = result.session;

    if (finished != null) return finished;

    if (!result.isCorrect) return session;

    final next = result.next;

    if (next != null) {
      return session.copyWith(current: next, players: _scored(session, result));
    }

    // Mid-line: the server applied the solver's move and the scripted reply and
    // handed back the position it computed, which is the one we must render.
    return session.copyWith(
      current: serve.copyWith(fen: result.fen ?? serve.fen, ply: serve.ply + 2),
      players: _scored(session, result),
    );
  }

  List<PuzzlePlayer> _scored(PuzzleSession session, PuzzleMoveResult result) =>
      session.players
          .map(
            (player) => player.isYou
                ? player.copyWith(
                    score: result.score,
                    solved: result.solvedCount,
                    misses: result.misses,
                    combo: result.combo,
                  )
                : player,
          )
          .toList();
}
