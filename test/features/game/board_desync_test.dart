// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _gameId = 'g1';

const _e4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');
const _e5 = Move(number: 2, from: 'e7', to: 'e5', san: 'e5', uci: 'e7e5');
const _nf3 = Move(number: 3, from: 'g1', to: 'f3', san: 'Nf3', uci: 'g1f3');
const _nc6 = Move(number: 4, from: 'b8', to: 'c6', san: 'Nc6', uci: 'b8c6');

// As scalachess writes them: no en-passant square unless a capture is on.
const _fenAfterE4 =
    'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';
const _fenAfterE5 =
    'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';
const _fenAfterNf3 =
    'rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1 2';
const _fenAfterNc6 =
    'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3';

// Crazyhouse, as scalachess writes it: both hands after the eighth rank.
const _zhE4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');
const _zhD5 = Move(number: 2, from: 'd7', to: 'd5', san: 'd5', uci: 'd7d5');
const _zhExd5 = Move(number: 3, from: 'e4', to: 'd5', san: 'exd5', uci: 'e4d5');
const _zhQxd5 = Move(number: 4, from: 'd8', to: 'd5', san: 'Qxd5', uci: 'd8d5');
const _zhPawnDropE3 = Move(number: 5, to: 'e3', san: 'P@e3', uci: 'P@e3');
const _zhStartFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR/ w KQkq - 0 1';
const _zhFenAfterE4 =
    'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR/ b KQkq - 0 1';
const _zhFenAfterD5 =
    'rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR/ w KQkq - 0 2';
const _zhFenAfterExd5 =
    'rnbqkbnr/ppp1pppp/8/3P4/8/8/PPPP1PPP/RNBQKBNR/P b KQkq - 0 2';
const _zhFenAfterQxd5 =
    'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3';
const _zhFenAfterPawnDropE3 =
    'rnb1kbnr/ppp1pppp/8/3q4/8/4P3/PPPP1PPP/RNBQKBNR/p b KQkq - 0 3';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// The wire, without the wire: frames go in through [frames]; a snapshot the
/// feed asks for is counted, not served — the test decides what comes back.
class _FakeGameRepository implements GameRepository {
  _FakeGameRepository({this.variant = .classic});

  final GameVariant variant;
  final frames = StreamController<GameState>.broadcast();
  var snapshotRequests = 0;

  @override
  Future<Game> getById(String id) async =>
      Game.defaults().copyWith(id: id, variant: variant);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() => snapshotRequests++;
}

/// The snapshot the server pushes on SUBSCRIBE: the full move list so far.
GameState _snapshot(List<Move> moves, String fen, {String? startFen}) =>
    GameState(
      id: _gameId,
      receivedAt: DateTime(2026, 9, 17, 18, 0),
      status: .inProgress,
      currentRoundNumber: 1,
      currentSide: moves.length.isEven ? .white : .black,
      moves: moves,
      lastMove: moves.lastOrNull,
      fen: fen,
      startFen: startFen,
    );

/// A short frame: the move, and the board the server holds after it.
GameState _frame(Move move, String fen) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 17, 18, 1),
  status: .inProgress,
  currentRoundNumber: 1,
  currentSide: move.number!.isEven ? .white : .black,
  lastMove: move,
  fen: fen,
);

Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(5)) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _FakeGameRepository repository;
  late _RecordingSink sink;
  late ProviderContainer container;

  void setUpGame({GameVariant variant = .classic}) {
    repository = _FakeGameRepository(variant: variant);
    sink = _RecordingSink();
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameRepositoryProvider(_gameId).overrideWithValue(repository),
        clientErrorSinkProvider.overrideWithValue(sink),
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 0,
            pendingUsd: 0,
            currency: 'USDT',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(repository.frames.close);
  }

  Future<void> send(GameState frame) async {
    repository.frames.add(frame);
    await _settle();
  }

  Future<GameState> firstFrame(GameState frame) async {
    container.listen(gameStateFeedProvider(_gameId), (_, _) {});

    // The feed subscribes only once the lobby record has loaded.
    await _settle();
    await send(frame);

    return container.read(gameStateFeedProvider(_gameId).future);
  }

  GameState? current() => container.read(gameStateFeedProvider(_gameId)).value;

  List<ClientErrorReport> desyncReports() =>
      sink.reports.where((r) => r.source == 'game:frames').toList();

  group('a board that holds a ply the server never sent', () {
    setUp(setUpGame);

    test(
      'GR-FRAME-02: is undone back to the frame and reported once',
      () async {
        await firstFrame(_snapshot(const [_e4], _fenAfterE4));
        await send(_frame(_e5, _fenAfterE5));

        // Whatever put it there — the phantom 19.Qxf3 of 9je9uqI5 was a SAN
        // replayed for the wrong side — the board is a ply ahead of the server.
        final bishop.Game board = await container.read(
          bishopGameProvider(_gameId, 1),
        );

        board.makeMove(board.getMoveSan('Nf3')!);

        // The evaluation frame that follows a move repeats it.
        await send(_frame(_e5, _fenAfterE5));

        expect(current()?.history.length, 2);
        expect(current()?.fen, startsWith('rnbqkbnr/pppp1ppp/8/4p3/4P3/8'));
        expect(current()?.legalMoves.keys, contains('g1'));
        expect(repository.snapshotRequests, 0);

        final reports = desyncReports();

        expect(reports, hasLength(1));
        expect(reports.single.kind, ClientErrorKind.realtime);
        expect(reports.single.message, startsWith('board desync'));
        expect(reports.single.message.split('\n').first, isNot(contains('/')));
        expect(reports.single.message, contains(_fenAfterE5));
      },
    );
  });

  group('a board the frame cannot be applied to', () {
    setUp(setUpGame);

    test('GR-FRAME-03: asks the server for a snapshot, once per ply', () async {
      await firstFrame(_snapshot(const [_e4], _fenAfterE4));

      // Black's reply never arrived; the move frame alone cannot say what
      // was missed, and Nf3 is not a move black has.
      await send(_frame(_nf3, _fenAfterNf3));

      expect(current()?.history.length, 1);
      expect(repository.snapshotRequests, 1);
      expect(desyncReports(), hasLength(1));

      // The evaluation frame repeats the move: still out of sync, but one
      // snapshot per ply is the most the server is asked for.
      await send(_frame(_nf3, _fenAfterNf3));

      expect(repository.snapshotRequests, 1);
      expect(desyncReports(), hasLength(1));

      // The snapshot arrives and the board catches up.
      await send(_snapshot(const [_e4, _e5, _nf3], _fenAfterNf3));

      expect(current()?.history.length, 3);

      await send(_frame(_nc6, _fenAfterNc6));

      expect(current()?.history.length, 4);
      expect(repository.snapshotRequests, 1);
      expect(desyncReports(), hasLength(1));
    });
  });

  group('a frame without a board', () {
    setUp(setUpGame);

    test('is not compared', () async {
      await firstFrame(_snapshot(const [_e4], _fenAfterE4));

      await send(
        GameState(
          id: _gameId,
          receivedAt: DateTime(2026, 9, 17, 18, 2),
          status: .waitingForOpponent,
          currentRoundNumber: 1,
        ),
      );

      expect(desyncReports(), isEmpty);
      expect(repository.snapshotRequests, 0);
    });
  });

  group('a crazyhouse board', () {
    setUp(() => setUpGame(variant: .crazyHouse));

    test(
      'GR-DROP-06: whose hands disagree with the frame is out of sync',
      () async {
        await firstFrame(
          _snapshot(const [_zhE4, _zhD5, _zhExd5, _zhQxd5], _zhFenAfterQxd5),
        );

        expect(desyncReports(), isEmpty);

        // Every rank agrees; the server holds no pawn in black's hand, the
        // board one. Replaying the ply cannot change who holds what, so only
        // a snapshot can settle it.
        await send(
          _frame(
            _zhQxd5,
            'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/P w KQkq - 0 3',
          ),
        );

        final reports = desyncReports();

        expect(reports, hasLength(1));
        expect(reports.single.message, contains('snapshot requested'));
        expect(repository.snapshotRequests, 1);
      },
    );

    test('agrees with hands the server writes after the board and the board '
        'writes inside it', () async {
      await firstFrame(_snapshot(const [], _zhStartFen));
      await send(_frame(_zhE4, _zhFenAfterE4));
      await send(_frame(_zhD5, _zhFenAfterD5));
      await send(_frame(_zhExd5, _zhFenAfterExd5));
      await send(_frame(_zhQxd5, _zhFenAfterQxd5));
      await send(_frame(_zhPawnDropE3, _zhFenAfterPawnDropE3));

      expect(current()?.history.length, 5);
      expect(desyncReports(), isEmpty);
      expect(repository.snapshotRequests, 0);
    });
  });

  group('a Chess960 round', () {
    setUp(() => setUpGame(variant: .chess960));

    test('starts from the back rank the server drew', () async {
      const startFen =
          'bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w KQkq - 0 1';

      await firstFrame(_snapshot(const [], startFen));

      expect(
        current()?.fen,
        startsWith('bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w'),
      );
      expect(desyncReports(), isEmpty);
      expect(repository.snapshotRequests, 0);
    });

    test(
      'GR-FRAME-10: a mid-round snapshot seeds the board from the start position it names',
      () async {
        // A reconnect after 1.e4 e5: the snapshot carries the current position,
        // the two plies, and where the round started. Without the last a board
        // built from the variant alone could not replay the first ply.
        const startFen =
            'bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w KQkq - 0 1';

        const afterE4E5 =
            'bbqnnrkr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/BBQNNRKR w KQkq - 0 2';

        await firstFrame(
          _snapshot(const [_e4, _e5], afterE4E5, startFen: startFen),
        );

        expect(current()?.fen, startsWith('bbqnnrkr/pppp1ppp/8/4p3/4P3/8'));
        expect(current()?.history, hasLength(2));
        expect(desyncReports(), isEmpty);
        expect(repository.snapshotRequests, 0);
      },
    );
  });
}
