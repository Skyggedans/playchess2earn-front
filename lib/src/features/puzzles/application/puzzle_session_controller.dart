import 'dart:async';

import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzle_telemetry_recorder.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'puzzle_session_controller.g.dart';

/// How long after the start stamp the session is re-read — a little slack so
/// the request lands after the server has opened play, not on the boundary.
const _startSettle = Duration(milliseconds: 150);

/// How long after the deadline the session is re-read: the server's sweeper
/// closes an expired session on a one-second tick.
const _deadlineGrace = Duration(seconds: 1);

const _maxOverdueChecks = 5;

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
  /// Fires when the countdown's start stamp passes.
  Timer? _startTimer;

  /// Fires when the session's clock runs out.
  Timer? _deadlineTimer;

  /// How many times the deadline fired on a session the server still called
  /// live — the sweeper runs every second, so a few tries are plenty.
  int _overdueChecks = 0;

  /// The counts a paid move carries (EG-821); null on a free session, which
  /// sends none.
  PuzzleTelemetryRecorder? _telemetry;

  @override
  Future<PuzzleSolveState> build(String sessionId) async {
    ref.onDispose(_cancelTimers);

    final session = await ref
        .read(getPuzzleSessionUseCaseProvider)
        .call(sessionId);

    // A matched field also has a shared scoreboard: opponents' scores, seats
    // filling, the start stamp. It never carries a position, so folding it in
    // cannot leak the puzzle being raced. A rush run has nobody to share with,
    // but the server announces its expiry on the same topic, which is how a
    // run whose clock hit zero learns it is over.
    if (session.mode.isMatched || session.mode == .rush) {
      _listenToScoreboard(sessionId);
    }

    if (session.mode.isPaid) _startTelemetry(session);

    _schedule(session);

    return PuzzleSolveState(session: session);
  }

  /// Starts counting what happens on each paid position: focus changes from
  /// the device, pointer activity from the board.
  void _startTelemetry(PuzzleSession session) {
    final signals = ref.watch(puzzleFocusSignalsProvider);

    final recorder = PuzzleTelemetryRecorder(
      platform: currentPuzzleClientPlatform(),
      isWebdriver: signals.isWebdriver,
    );

    _telemetry = recorder;
    _showPosition(session.current);

    final subscription = signals.events.listen(recorder.recordFocus);

    ref.onDispose(subscription.cancel);

    // Whatever puts a different position on screen — a move, a broadcast, a
    // re-read — starts the counts over.
    listenSelf((_, next) => _showPosition(next.value?.current));
  }

  void _showPosition(PuzzleServe? serve) {
    if (serve == null) return;

    _telemetry?.showPosition(ordinal: serve.ordinal, ply: serve.ply);
  }

  /// A press, move or release of a pointer on the board. Counted on a paid
  /// session only.
  void recordPointer() => _telemetry?.recordPointer();

  /// A mouse over the board. Noted on a paid session only.
  void recordHover() => _telemetry?.recordHover();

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
  /// numbers. The broadcast has no position and no per-viewer payout in it, so
  /// whenever the session moves to a new phase — the field filled, play began,
  /// the session closed — or is running with no puzzle on screen, the session is
  /// re-read: that is the only way the opener of a table gets their puzzle, and
  /// the only way a closed session shows what the viewer actually won.
  void _applyScoreboard(PuzzleSessionStompModel update) {
    final current = state.value;

    if (current == null) return;

    final live = puzzleStompModelToSession(update, current.session);

    state = AsyncData(current.copyWith(session: live));

    final hasNewPhase = live.status != current.session.status;
    final isMissingPuzzle = live.status == .running && live.current == null;

    if (hasNewPhase || isMissingPuzzle) {
      unawaited(_refresh());

      return;
    }

    _schedule(live);
  }

  /// Re-reads the session from the server and puts it on screen.
  ///
  /// A failure keeps what is already showing: the next broadcast or timer
  /// tries again, and a blank screen would help nobody.
  Future<void> _refresh() async {
    final current = state.value;

    if (current == null) return;

    try {
      final session = await ref
          .read(getPuzzleSessionUseCaseProvider)
          .call(current.session.id);

      if (!ref.mounted) return;

      final latest = state.value ?? current;
      final isNewPuzzle = latest.current?.ordinal != session.current?.ordinal;

      state = AsyncData(
        latest.copyWith(
          session: session,
          clearHint: isNewPuzzle,
          clearLastResult: isNewPuzzle,
        ),
      );

      _schedule(session);
    } catch (_) {
      // Keep the session on screen; see above.
    }
  }

  /// Arms the timers a session's own stamps call for.
  ///
  /// Both are read against the snapshot's server clock, so they fire when the
  /// server says rather than when this device thinks.
  void _schedule(PuzzleSession session) {
    _cancelTimers();

    if (!session.status.isLive) return;

    if (session.isCountingDown) {
      _startTimer = Timer(session.untilStart + _startSettle, _onStart);
    }

    final remaining = session.remaining;

    if (remaining == null || session.status != .running) return;

    if (remaining == Duration.zero) {
      if (_overdueChecks >= _maxOverdueChecks) return;

      _overdueChecks++;
    }

    _deadlineTimer = Timer(remaining + _deadlineGrace, _refresh);
  }

  /// The start stamp has passed: lift the veil, then re-read the session for
  /// the puzzle and a fresh server clock.
  void _onStart() {
    final current = state.value;
    final starts = current?.session.startsAt;

    if (current == null || starts == null) return;

    state = AsyncData(
      current.copyWith(session: current.session.copyWith(serverNow: starts)),
    );

    unawaited(_refresh());
  }

  void _cancelTimers() {
    _startTimer?.cancel();
    _deadlineTimer?.cancel();
  }

  /// Submits a move and folds the server's verdict back into the state.
  ///
  /// A rejected move leaves [PuzzleSolveState.session] untouched, so the board
  /// re-renders the position it already had and the piece snaps back. A
  /// request that fails outright does the same, re-reads the session in case
  /// it moved on without us, and rethrows so the screen can say so.
  ///
  /// A paid move carries what happened on its position since it was shown;
  /// [inputKind] is how the board saw it made.
  Future<void> submitMove(
    String uci, {
    PuzzleInputKind inputKind = .unknown,
  }) async {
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
            telemetry: _telemetry?.snapshot(inputKind: inputKind),
          );

      final session = _applyResult(current.session, result, serve);

      state = AsyncData(
        current.copyWith(
          session: session,
          lastResult: result,
          isSubmitting: false,
          clearHint: result.isCorrect,
        ),
      );

      _schedule(session);

      if (result.isSolved) {
        ref
            .read(analyticsProvider)
            .log(AnalyticsEvent.puzzleSolved(theme: result.theme));
      }
    } catch (_) {
      if (ref.mounted) {
        state = AsyncData(
          (state.value ?? current).copyWith(isSubmitting: false),
        );

        unawaited(_refresh());
      }

      rethrow;
    }
  }

  /// Asks for the from-square. Free, but the server halves the puzzle's points
  /// and drops its rating credit.
  ///
  /// A failure leaves the state as it was and rethrows for the screen to report.
  Future<void> requestHint() async {
    final current = state.value;
    final serve = current?.current;

    if (current == null || serve == null) return;

    final hint = await ref
        .read(requestPuzzleHintUseCaseProvider)
        .call(sessionId: current.session.id, ordinal: serve.ordinal);

    if (!ref.mounted) return;

    state = AsyncData(
      (state.value ?? current).copyWith(hintSquare: hint.fromSquare),
    );
  }

  /// Finish early, in a tournament: the server freezes the viewer's score and
  /// the session runs on for the others. The response is the session as it
  /// now stands, with the viewer marked finished.
  ///
  /// A failure leaves the state as it was and rethrows for the screen.
  Future<void> finishEarly() async {
    final current = state.value;

    if (current == null || current.isSubmitting) return;

    final session = await ref
        .read(finishPuzzleSessionUseCaseProvider)
        .call(current.session.id);

    if (!ref.mounted) return;

    state = AsyncData(
      (state.value ?? current).copyWith(session: session, clearHint: true),
    );

    _schedule(session);
  }

  /// Leaves the session. In a running tournament that is the viewer's own
  /// finish (EG-781): the server's whole-session leave would end the run for
  /// the rest of the field, so the score freezes and the field plays on.
  Future<void> leave() async {
    final current = state.value;

    if (current == null) return;

    if (current.session.isFinishable) return finishEarly();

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
