import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzle_session_controller.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_session_realtime_datasource.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';

import '../../support/recording_analytics.dart';

const _id = 'sess01';

final _now = DateTime(2026, 8, 1, 10);

PuzzlePlayer _you({
  PuzzlePlayerOutcome outcome = .pending,
  double payout = 0,
  int? place,
}) => PuzzlePlayer(
  nickname: 'winged004',
  score: 3,
  solved: 1,
  misses: 0,
  combo: 1,
  outcome: outcome,
  payout: payout,
  isYou: true,
  place: place,
);

PuzzlePlayer _rival() => const PuzzlePlayer(
  nickname: 'rival',
  score: 0,
  solved: 0,
  misses: 0,
  combo: 0,
  outcome: .pending,
  payout: 0,
  isYou: false,
);

PuzzleServe _serve({int ply = 0}) => PuzzleServe(
  ordinal: 0,
  fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1',
  sideToMove: 'white',
  rating: 1200,
  moveCount: 1,
  ply: ply,
  servedAt: _now,
);

PuzzleSession _session({
  PuzzleMode mode = .duel,
  PuzzleSessionStatus status = .running,
  PuzzleServe? current,
  List<PuzzlePlayer>? players,
  DateTime? serverNow,
  DateTime? startsAt,
  DateTime? deadlineAt,
}) => PuzzleSession(
  id: _id,
  mode: mode,
  status: status,
  stake: 10,
  pot: 20,
  seats: 2,
  serverNow: serverNow ?? _now,
  startsAt: startsAt,
  deadlineAt: deadlineAt,
  players: players ?? [_you(), _rival()],
  current: current,
);

PuzzleSessionStompModel _broadcast({
  String status = 'RUNNING',
  String mode = 'DUEL',
  DateTime? serverNow,
  DateTime? startsAt,
}) => PuzzleSessionStompModel.fromJson({
  'id': _id,
  'mode': mode,
  'status': status,
  'seats': 2,
  'seatsTaken': 2,
  'serverNow': (serverNow ?? _now).millisecondsSinceEpoch,
  'startsAt': startsAt?.millisecondsSinceEpoch,
  'players': [
    {
      'nickname': 'winged004',
      'score': 3,
      'solved': 1,
      'misses': 0,
      'isDone': false,
    },
    {
      'nickname': 'rival',
      'score': 0,
      'solved': 0,
      'misses': 0,
      'isDone': false,
    },
  ],
});

/// A repository whose every answer is scripted by the test.
///
/// [sessions] is consumed one per `getSession` call and the last one repeats,
/// so a test states the reconnect snapshots in the order the server would
/// hand them out.
class _FakeRepository implements PuzzlesRepository {
  _FakeRepository({required this.sessions, this.onSubmit, this.onHint});

  final List<PuzzleSession> sessions;
  final Future<PuzzleMoveResult> Function()? onSubmit;
  final Future<PuzzleHint> Function()? onHint;

  int getCalls = 0;
  int finishCalls = 0;
  int leaveCalls = 0;

  /// What each submitted move carried, in order — null for a move sent
  /// without telemetry.
  final telemetry = <PuzzleMoveTelemetry?>[];

  @override
  Future<PuzzleSession> getSession(String sessionId) async {
    final index = getCalls < sessions.length ? getCalls : sessions.length - 1;

    getCalls++;

    return sessions[index];
  }

  @override
  Future<PuzzleSession> finish(String sessionId) async {
    finishCalls++;

    return sessions.last;
  }

  @override
  Future<PuzzleSession> leave(String sessionId) async {
    leaveCalls++;

    return sessions.last;
  }

  @override
  Future<PuzzleMoveResult> submitMove({
    required String sessionId,
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
    PuzzleMoveTelemetry? telemetry,
  }) {
    this.telemetry.add(telemetry);

    return onSubmit!();
  }

  @override
  Future<PuzzleHint> requestHint({
    required String sessionId,
    required int ordinal,
  }) => onHint!();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFocusSignals implements PuzzleFocusSignals {
  final controller = StreamController<PuzzleFocusEvent>.broadcast();

  @override
  Stream<PuzzleFocusEvent> get events => controller.stream;

  @override
  bool get isWebdriver => true;

  @override
  void dispose() {}
}

class _FakeRealtime implements PuzzleSessionRealtimeDataSource {
  final controller = StreamController<PuzzleSessionStompModel>.broadcast();

  bool isWatched = false;

  @override
  Stream<PuzzleSessionStompModel> watchSession() {
    isWatched = true;

    return controller.stream;
  }
}

typedef _Harness = ({
  ProviderContainer container,
  _FakeRepository repository,
  _FakeRealtime realtime,
  _FakeFocusSignals focus,
  RecordingAnalyticsSink analytics,
});

Future<_Harness> _start(_FakeRepository repository) async {
  final realtime = _FakeRealtime();
  final focus = _FakeFocusSignals();
  final analytics = RecordingAnalyticsSink();

  final container = ProviderContainer.test(
    overrides: [
      analyticsSinkProvider.overrideWithValue(analytics),
      puzzlesRepositoryProvider.overrideWithValue(repository),
      puzzleSessionRealtimeProvider(_id).overrideWithValue(realtime),
      puzzleFocusSignalsProvider.overrideWithValue(focus),
    ],
  );

  // Keep the autoDispose controller alive for the whole test.
  container.listen(puzzleSessionControllerProvider(_id), (_, _) {});

  await container.read(puzzleSessionControllerProvider(_id).future);

  return (
    container: container,
    repository: repository,
    realtime: realtime,
    focus: focus,
    analytics: analytics,
  );
}

PuzzleSolveState _state(_Harness h) =>
    h.container.read(puzzleSessionControllerProvider(_id)).requireValue;

Future<void> _settle([Duration by = const Duration(milliseconds: 20)]) =>
    Future<void>.delayed(by);

void main() {
  group('the table opener', () {
    test('gets the puzzle once the field fills, not a result card', () async {
      // The server answers the player who opened a table with no position —
      // there is no puzzle until the last seat is taken. The broadcast that
      // says the field is full carries no position either, by design, so the
      // controller has to go and fetch it.
      final h = await _start(
        _FakeRepository(
          sessions: [
            _session(status: .matching, players: [_you()]),
            _session(current: _serve()),
          ],
        ),
      );

      expect(_state(h).current, isNull);

      h.realtime.controller.add(_broadcast());
      await _settle();

      expect(h.repository.getCalls, 2);
      expect(_state(h).current?.fen, _serve().fen);
    });

    test('refetches a running session that still has no puzzle', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [
            _session(),
            _session(current: _serve()),
          ],
        ),
      );

      h.realtime.controller.add(_broadcast());
      await _settle();

      expect(_state(h).current, isNotNull);
    });

    test('a scoreboard with nothing new does not refetch', () async {
      final h = await _start(
        _FakeRepository(sessions: [_session(current: _serve())]),
      );

      h.realtime.controller.add(_broadcast());
      await _settle();

      expect(h.repository.getCalls, 1);
    });
  });

  group('the countdown', () {
    test('lifts once the start stamp passes', () async {
      // The veil compares the start stamp with the snapshot's server clock,
      // which nothing advances on its own — so without a timer the board
      // would stay locked under "GO" for ever.
      final starts = _now.add(const Duration(milliseconds: 80));

      final h = await _start(
        _FakeRepository(
          sessions: [
            _session(current: _serve(), startsAt: starts),
            _session(
              current: _serve(),
              startsAt: starts,
              serverNow: starts.add(const Duration(milliseconds: 5)),
            ),
          ],
        ),
      );

      expect(_state(h).session.isCountingDown, isTrue);

      await _settle(const Duration(milliseconds: 400));

      expect(_state(h).session.isCountingDown, isFalse);
    });
  });

  group('a session closed over the socket', () {
    test('shows the viewer’s own payout, not the stale pending one', () async {
      // The broadcast has no per-viewer payout in it; folding it alone would
      // leave "you" pending with nothing paid and a win would read "No payout".
      final h = await _start(
        _FakeRepository(
          sessions: [
            _session(current: _serve()),
            _session(
              status: .settled,
              players: [
                _you(outcome: .won, payout: 18.8, place: 1),
                _rival(),
              ],
            ),
          ],
        ),
      );

      h.realtime.controller.add(_broadcast(status: 'SETTLED'));
      await _settle();

      final you = _state(h).session.you;

      expect(_state(h).session.status, PuzzleSessionStatus.settled);
      expect(you?.outcome, PuzzlePlayerOutcome.won);
      expect(you?.payout, 18.8);
      expect(you?.place, 1);
    });
  });

  group('a rush run', () {
    PuzzleSession rush({
      PuzzleSessionStatus status = .running,
      DateTime? deadlineAt,
    }) => _session(
      mode: .rush,
      status: status,
      current: status.isLive ? _serve() : null,
      players: [_you(outcome: status.isOver ? .lost : .pending)],
      deadlineAt: deadlineAt,
    );

    test('follows its own topic, so the server’s expiry reaches it', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [
            rush(),
            rush(status: .settled),
          ],
        ),
      );

      expect(h.realtime.isWatched, isTrue);

      h.realtime.controller.add(_broadcast(mode: 'RUSH', status: 'SETTLED'));
      await _settle();

      expect(_state(h).session.status, PuzzleSessionStatus.settled);
    });

    test('re-reads the session once its clock runs out', () async {
      // The broadcast is the fast path; the clock is the floor — a socket that
      // dropped the expiry must not leave the run sitting at 0:00.
      final h = await _start(
        _FakeRepository(
          sessions: [
            rush(deadlineAt: _now.add(const Duration(milliseconds: 50))),
            rush(status: .settled),
          ],
        ),
      );

      await _settle(const Duration(milliseconds: 1800));

      expect(_state(h).session.status, PuzzleSessionStatus.settled);
    });
  });

  group('leaving', () {
    test('a running tournament finishes the viewer\'s run instead of '
        'abandoning the field', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [_session(mode: .tournament, current: _serve())],
        ),
      );

      await h.container
          .read(puzzleSessionControllerProvider(_id).notifier)
          .leave();

      expect(h.repository.finishCalls, 1);
      expect(h.repository.leaveCalls, 0);
    });

    test('a duel still leaves the session', () async {
      final h = await _start(
        _FakeRepository(sessions: [_session(current: _serve())]),
      );

      await h.container
          .read(puzzleSessionControllerProvider(_id).notifier)
          .leave();

      expect(h.repository.leaveCalls, 1);
      expect(h.repository.finishCalls, 0);
    });
  });

  group('a request that fails', () {
    test('a rejected move keeps the session on screen', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [_session(current: _serve())],
          onSubmit: () async => throw Exception('409'),
        ),
      );

      final notifier = h.container.read(
        puzzleSessionControllerProvider(_id).notifier,
      );

      await expectLater(notifier.submitMove('a1a8'), throwsException);
      await _settle();

      final value = h.container.read(puzzleSessionControllerProvider(_id));

      expect(value.hasError, isFalse);
      expect(value.requireValue.isSubmitting, isFalse);
      expect(value.requireValue.current?.fen, _serve().fen);
    });

    test('a failed hint keeps the session and reports it', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [_session(current: _serve())],
          onHint: () async => throw Exception('500'),
        ),
      );

      final notifier = h.container.read(
        puzzleSessionControllerProvider(_id).notifier,
      );

      await expectLater(notifier.requestHint(), throwsException);

      final value = h.container.read(puzzleSessionControllerProvider(_id));

      expect(value.hasError, isFalse);
      expect(value.requireValue.hintSquare, isNull);
    });
  });

  group('move telemetry (EG-821)', () {
    PuzzleMoveResult advanced({PuzzleServe? next}) => PuzzleMoveResult(
      isCorrect: true,
      isSolved: next != null,
      result: next != null ? .solved : .pending,
      points: 1,
      score: 4,
      solvedCount: 2,
      misses: 0,
      combo: 2,
      fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 2 2',
      next: next,
    );

    PuzzleSessionController notifier(_Harness h) =>
        h.container.read(puzzleSessionControllerProvider(_id).notifier);

    test(
      'a paid move carries what happened since its position was shown',
      () async {
        final h = await _start(
          _FakeRepository(
            sessions: [_session(current: _serve())],
            onSubmit: () async => advanced(),
          ),
        );

        h.focus.controller
          ..add(.blurred)
          ..add(.blurred);
        await _settle();

        notifier(h)
          ..recordPointer()
          ..recordPointer()
          ..recordHover();

        await notifier(h).submitMove('a1a8', inputKind: .drag);

        final sent = h.repository.telemetry.single!;

        expect(sent.blurCount, 2);
        expect(sent.pointerEvents, 2);
        expect(sent.hasHoveredBeforeMove, isTrue);
        expect(sent.inputKind, PuzzleInputKind.drag);
        expect(sent.isWebdriver, isTrue);
        // The test platform is forced to Android.
        expect(sent.platform, PuzzleClientPlatform.android);
      },
    );

    test('the counts start over on the next position', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [_session(current: _serve())],
          onSubmit: () async => advanced(),
        ),
      );

      h.focus.controller.add(.blurred);
      await _settle();
      notifier(h).recordPointer();

      await notifier(h).submitMove('a1a8', inputKind: .tap);

      // The reply has been played and a new ply is on the board.
      await notifier(h).submitMove('a8b8', inputKind: .tap);

      final second = h.repository.telemetry.last!;

      expect(h.repository.telemetry, hasLength(2));
      expect(second.blurCount, 0);
      expect(second.pointerEvents, 0);
    });

    test('GA4 hears of a puzzle solved to its last move, and only of that '
        '(EG-871)', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [_session(current: _serve())],
          onSubmit: () async => advanced(),
        ),
      );

      await notifier(h).submitMove('a1a8', inputKind: .tap);

      expect(h.analytics.events, isEmpty);

      final solved = await _start(
        _FakeRepository(
          sessions: [_session(current: _serve())],
          onSubmit: () async => advanced(next: _serve()),
        ),
      );

      await notifier(solved).submitMove('a1a8', inputKind: .tap);

      expect(solved.analytics.names, ['puzzle_solved']);
    });

    test('a rejected move keeps counting on the same position', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [_session(current: _serve())],
          onSubmit: () async => const PuzzleMoveResult(
            isCorrect: false,
            isSolved: false,
            result: .pending,
            points: 0,
            score: 3,
            solvedCount: 1,
            misses: 1,
            combo: 0,
          ),
        ),
      );

      h.focus.controller.add(.blurred);
      await _settle();

      await notifier(h).submitMove('a1a7');
      await notifier(h).submitMove('a1a8');

      expect(h.repository.telemetry.last!.blurCount, 1);
    });

    test('a free session sends no telemetry at all', () async {
      final h = await _start(
        _FakeRepository(
          sessions: [
            _session(mode: .free, current: _serve(), players: [_you()]),
          ],
          onSubmit: () async => advanced(),
        ),
      );

      h.focus.controller.add(.blurred);
      await _settle();

      await notifier(h).submitMove('a1a8');

      expect(h.repository.telemetry.single, isNull);
    });
  });
}
