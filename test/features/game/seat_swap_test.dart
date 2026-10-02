// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

// Every rematch swaps the colours (EG-501): the player who was black in one
// round plays white in the next, on the same board id. The client learns it
// from the frame that opens the round, and everything that turns a side into a
// player — whose board this is, which way it faces, whose number stands by
// which name — follows from there.

const _gameId = 'g1';
const _alice = User(id: 1, nickname: 'alice');
const _bob = User(id: 2, nickname: 'bob');

const _e4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');

/// The wire, without the wire: frames go in through [frames].
class _FakeGameRepository implements GameRepository {
  final frames = StreamController<GameState>.broadcast();

  @override
  Future<Game> getById(String id) async => Game.defaults().copyWith(id: id);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() {}
}

/// A full frame — the snapshot, a rematch offer, the start of a round: the one
/// kind that names the seats.
GameState _seated({
  required int round,
  required User white,
  required User black,
  int whiteScore = 0,
  int blackScore = 0,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 10, 2, 12, round),
  status: .started,
  currentRoundNumber: round,
  currentSide: .white,
  whitePlayerNickname: white.nickname,
  blackPlayerNickname: black.nickname,
  lobbyGame: Game.defaults().copyWith(
    id: _gameId,
    whitePlayer: white,
    blackPlayer: black,
  ),
  whitePlayerScore: whiteScore,
  blackPlayerScore: blackScore,
);

/// Round 1 resigned by bob: alice, white, wins it. A short frame — no seats.
GameState _round1Won() => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 10, 2, 12, 5),
  status: .resigned,
  currentRoundNumber: 1,
  winnerSide: .white,
  whitePlayerScore: 1,
  blackPlayerScore: 0,
);

Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(5)) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _FakeGameRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _FakeGameRepository();
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _alice),
        gameRepositoryProvider(_gameId).overrideWithValue(repository),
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

  Future<GameState> firstFrame(GameState frame) async {
    container.listen(gameStateFeedProvider(_gameId), (_, _) {});

    // The feed subscribes only once the lobby record has loaded.
    await _settle();
    repository.frames.add(frame);

    return container.read(gameStateFeedProvider(_gameId).future);
  }

  GameState? current() => container.read(gameStateFeedProvider(_gameId)).value;

  Future<void> send(GameState frame) async {
    repository.frames.add(frame);
    await _settle();
  }

  Future<void> playRound1() async {
    final first = await firstFrame(
      _seated(round: 1, white: _alice, black: _bob),
    );

    expect(first.ownSide, GameSide.white);

    await send(_round1Won());
  }

  test(
    'GR-ROUND-11: when a rematch swaps the seats, the player who was black plays white',
    () async {
      await playRound1();

      await send(_seated(round: 2, white: _bob, black: _alice, blackScore: 1));

      expect(current()?.ownSide, GameSide.black);
      expect(current()?.isSpectator, isFalse);
      expect(current()?.whitePlayerNickname, 'bob');
      expect(current()?.blackPlayerNickname, 'alice');
      expect(current()?.lobbyGame?.whitePlayer?.nickname, 'bob');
      expect(current()?.lobbyGame?.blackPlayer?.nickname, 'alice');
    },
  );

  test(
    "GR-SCORE-01: a player's wins stay beside their name when the seats swap",
    () async {
      await playRound1();

      // Alice won round 1 as white; in round 2 she sits black, and the frame
      // that opens it says so — her win is now the black number.
      await send(_seated(round: 2, white: _bob, black: _alice, blackScore: 1));

      expect(current()?.blackPlayerNickname, 'alice');
      expect(current()?.blackPlayerScore, 1);
      expect(current()?.whitePlayerNickname, 'bob');
      expect(current()?.whitePlayerScore, 0);
    },
  );

  test('a frame that names no seats keeps the last ones', () async {
    await playRound1();
    await send(_seated(round: 2, white: _bob, black: _alice, blackScore: 1));

    // Bob's first move: a short frame, which never names the seats.
    await send(
      GameState(
        id: _gameId,
        receivedAt: DateTime(2026, 10, 2, 12, 7),
        status: .started,
        currentRoundNumber: 2,
        currentSide: .black,
        lastMove: _e4,
      ),
    );

    expect(current()?.status, GameStatus.started);
    expect(current()?.ownSide, GameSide.black);
    expect(current()?.whitePlayerNickname, 'bob');
    expect(current()?.blackPlayerNickname, 'alice');
    expect(current()?.lobbyGame?.whitePlayer?.nickname, 'bob');
  });
}
