// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _gameId = 'g1';

const _e4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');
const _e5 = Move(number: 2, from: 'e7', to: 'e5', san: 'e5', uci: 'e7e5');
const _c5 = Move(number: 2, from: 'c7', to: 'c5', san: 'c5', uci: 'c7c5');

// As scalachess writes them: no en-passant square unless a capture is on.
const _startFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
const _fenAfterE4 =
    'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';
const _fenAfterE5 =
    'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';
const _fenAfterC5 =
    'rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// The wire, without the wire: frames go in through [frames]; a snapshot the
/// feed asks for is counted, not served — the test decides what comes back.
class _FakeGameRepository implements GameRepository {
  final frames = StreamController<GameState>.broadcast();
  var snapshotRequests = 0;

  @override
  Future<Game> getById(String id) async => Game.defaults().copyWith(id: id);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() => snapshotRequests++;
}

/// The snapshot the server pushes on SUBSCRIBE: the full move list so far.
GameState _snapshot(
  List<Move> moves,
  String fen, {
  GameStatus status = .inProgress,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 22, 19, 0),
  status: status,
  currentRoundNumber: 1,
  currentSide: moves.length.isEven ? .white : .black,
  moves: moves,
  lastMove: moves.lastOrNull,
  halfMoves: moves.length,
  fen: fen,
);

/// The short frame a granted takeback publishes: status REVERT_MOVE, the
/// board one ply back, and the move before the one taken back as the last
/// move — none at all when the only move went.
GameState _takebackFrame({
  required Move? lastMove,
  required String fen,
  required int plies,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 22, 19, 1),
  status: .moveReverted,
  currentRoundNumber: 1,
  currentSide: plies.isEven ? .white : .black,
  lastMove: lastMove,
  halfMoves: plies,
  fen: fen,
);

/// A short frame: the move, and the board the server holds after it.
GameState _moveFrame(Move move, String fen) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 22, 19, 2),
  status: .inProgress,
  currentRoundNumber: 1,
  currentSide: move.number!.isEven ? .white : .black,
  lastMove: move,
  halfMoves: move.number!,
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

  setUp(() {
    repository = _FakeGameRepository();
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
  });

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

  Iterable<String?> sans() => current()?.history.map((m) => m.san) ?? const [];

  List<ClientErrorReport> desyncReports() =>
      sink.reports.where((r) => r.source == 'game:frames').toList();

  test(
    'GR-FRAME-11: a takeback frame takes exactly the last ply off the board',
    () async {
      // 1.e4 e5, then black's e5 is taken back: the frame says REVERT_MOVE,
      // names e4 as the last move and holds the board after it.
      await firstFrame(_snapshot(const [_e4, _e5], _fenAfterE5));
      await send(_takebackFrame(lastMove: _e4, fen: _fenAfterE4, plies: 1));

      expect(sans(), ['e4']);
      expect(current()?.fen, startsWith('rnbqkbnr/pppppppp/8/8/4P3/8'));
      expect(current()?.legalMoves.keys, contains('c7'));
      expect(desyncReports(), isEmpty);
      expect(repository.snapshotRequests, 0);

      // A reconnect while the board still says REVERT_MOVE: the snapshot
      // repeats the frame, with the move list this time, and takes nothing
      // more off the board.
      await send(_snapshot(const [_e4], _fenAfterE4, status: .moveReverted));

      expect(sans(), ['e4']);
      expect(desyncReports(), isEmpty);

      // Black plays something else in e5's place, at the same ply.
      await send(_moveFrame(_c5, _fenAfterC5));

      expect(sans(), ['e4', 'c5']);
      expect(current()?.fen, startsWith('rnbqkbnr/pp1ppppp/8/2p5/4P3/8'));
      expect(desyncReports(), isEmpty);
      expect(repository.snapshotRequests, 0);
    },
  );

  test('taking back the only move leaves the start position', () async {
    await firstFrame(_snapshot(const [_e4], _fenAfterE4));
    await send(_takebackFrame(lastMove: null, fen: _startFen, plies: 0));

    expect(sans(), isEmpty);
    expect(current()?.fen, startsWith('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP'));
    expect(current()?.legalMoves.keys, contains('e2'));
    expect(desyncReports(), isEmpty);
    expect(repository.snapshotRequests, 0);
  });
}
