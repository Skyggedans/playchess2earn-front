// A move names the ply it is. The server refuses a move naming another one,
// which is how a frame delivered twice, or replayed from an earlier position
// that has become legal again, is told from a move. The controller counts it
// from the board the real feed built — its history, plus one — and the wire
// key is `n`. This is the client's half of docs/game-rules.md GR-INTER-11.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _gameId = 'g1';
const _e4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');

/// The wire, without the wire: frames go in through [frames], the lobby
/// record the feed loads first is a plain classic board.
class _FakeGameRepository implements GameRepository {
  final frames = StreamController<GameState>.broadcast();

  @override
  Future<Game> getById(String id) async => Game.defaults().copyWith(id: id);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() {}
}

class _RecordingCommands extends Fake implements GameCommandRepository {
  final numbers = <int?>[];
  final drops = <(PieceRole, String, int?)>[];

  @override
  void move(
    String from,
    String to,
    String uci, {
    String? san,
    Piece? promotion,
    int? number,
    int? round,
  }) {
    numbers.add(number);
  }

  @override
  void drop(PieceRole role, String square, {int? number, int? round}) {
    drops.add((role, square, number));
  }
}

/// The snapshot the server pushes on SUBSCRIBE: the full move list so far.
GameState _snapshot(List<Move> moves) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 21, 16, 40),
  status: .inProgress,
  ownSide: .black,
  isSpectator: false,
  currentRoundNumber: 1,
  currentSide: moves.length.isEven ? .white : .black,
  moves: moves,
  lastMove: moves.lastOrNull,
);

/// The short frame that follows a move: only the move itself.
GameState _moveFrame(Move move) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 21, 16, 41),
  status: .inProgress,
  ownSide: .black,
  isSpectator: false,
  currentRoundNumber: 1,
  currentSide: move.number!.isEven ? .white : .black,
  lastMove: move,
);

/// Waits until the controller's own state — the one `move()` counts from —
/// holds [plies]; the feed applies a frame across several async steps and the
/// controller re-emits it one more step later.
Future<void> _untilControllerHolds(
  ProviderContainer container,
  int plies,
) async {
  for (final _ in Iterable<int>.generate(200)) {
    final held = container.read(gameControllerProvider(_gameId)).value;

    if (held != null && held.history.length == plies) return;

    await Future<void>.delayed(Duration.zero);
  }

  final feed = container.read(gameStateFeedProvider(_gameId)).value;
  final controller = container.read(gameControllerProvider(_gameId)).value;

  fail(
    'board never reached $plies plies: feed holds ${feed?.history.length}, '
    'controller holds ${controller?.history.length}',
  );
}

void main() {
  late _FakeGameRepository repository;
  late _RecordingCommands commands;
  late ProviderContainer container;

  setUp(() {
    repository = _FakeGameRepository();
    commands = _RecordingCommands();
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameRepositoryProvider(_gameId).overrideWithValue(repository),
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 0,
            pendingUsd: 0,
            currency: 'USDT',
          ),
        ),
        gameCommandsUseCaseProvider(_gameId).overrideWith(
          (ref) => GameCommandsUseCase(gameCommandRepository: commands),
        ),
      ],
    );

    addTearDown(container.dispose);
    addTearDown(repository.frames.close);
    // The controller is autoDispose: a subscription keeps it alive from the
    // first frame to the move, the way the board block does.
    final subscription = container.listen(
      gameControllerProvider(_gameId),
      (_, _) {},
    );

    addTearDown(subscription.close);
  });

  /// The feed subscribes to the wire only once the lobby record has loaded; a
  /// frame pushed into the broadcast stream before that is nobody's.
  Future<void> connected() async {
    while (!repository.frames.hasListener) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('GR-INTER-11: a move names its ply', () async {
    // The board is built by the real feed: a start snapshot, then white's
    // 1.e4. A pawn move resets bishop's fifty-move clock to zero, so only a
    // count of the plies actually on the board says black's reply is ply 2.
    await connected();
    repository.frames.add(_snapshot(const []));
    await _untilControllerHolds(container, 0);
    repository.frames.add(_moveFrame(_e4));
    await _untilControllerHolds(container, 1);

    await container
        .read(gameControllerProvider(_gameId).notifier)
        .move('e7', 'e5', 'e7e5');

    expect(commands.numbers, [2]);
  });

  test('a drop names its ply, as a move does', () async {
    await connected();
    repository.frames.add(_snapshot(const []));
    await _untilControllerHolds(container, 0);
    repository.frames.add(_moveFrame(_e4));
    await _untilControllerHolds(container, 1);

    await container
        .read(gameControllerProvider(_gameId).notifier)
        .drop(.pawn, 'e3');

    expect(commands.drops, [(PieceRole.pawn, 'e3', 2)]);
  });

  test('before the first frame a move names no ply', () async {
    // Nothing to count from yet: the server takes an unnamed ply as it comes.
    await container
        .read(gameControllerProvider(_gameId).notifier)
        .move('e2', 'e4', 'e2e4');

    expect(commands.numbers, [null]);
  });

  test('the ply travels as n', () {
    const move = StompMoveModel(
      fromSquare: 'g1',
      toSquare: 'f3',
      uci: 'g1f3',
      number: 3,
    );

    expect(move.toJson()['n'], 3);
  });
}
