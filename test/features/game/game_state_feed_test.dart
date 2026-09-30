// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/entities/position_evaluation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _gameId = 'g1';

const _e4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');
const _e5 = Move(number: 2, from: 'e7', to: 'e5', san: 'e5', uci: 'e7e5');
const _nf3 = Move(number: 3, from: 'g1', to: 'f3', san: 'Nf3', uci: 'g1f3');

const _fenAfterE5 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq';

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

/// The snapshot the server pushes on SUBSCRIBE: the full move list so far.
GameState _snapshot(List<Move> moves) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 16, 17, 37),
  status: .inProgress,
  currentRoundNumber: 1,
  currentSide: moves.length.isEven ? .white : .black,
  moves: moves,
  lastMove: moves.lastOrNull,
);

/// The short frame that follows a move: only the move itself.
GameState _moveFrame(Move move) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 16, 17, 38),
  status: .inProgress,
  currentRoundNumber: 1,
  currentSide: move.number!.isEven ? .white : .black,
  lastMove: move,
);

Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(5)) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// A settled frame of [round]: what ends a staked board.
GameState _settled(int round) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 9, 16, 17, 40),
  status: .resigned,
  currentRoundNumber: round,
  winnerSide: .black,
  isSettled: true,
);

void main() {
  late _FakeGameRepository repository;
  late ProviderContainer container;
  var balanceReads = 0;

  setUp(() {
    repository = _FakeGameRepository();
    balanceReads = 0;
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameRepositoryProvider(_gameId).overrideWithValue(repository),
        walletBalanceProvider.overrideWith((ref) async {
          balanceReads++;

          return const WalletBalance(
            availableUsd: 0,
            pendingUsd: 0,
            currency: 'USDT',
          );
        }),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(repository.frames.close);
    // Somebody is showing the balance, so an invalidation re-reads it.
    container.listen(walletBalanceProvider, (_, _) {});
  });

  Future<GameState> firstFrame(GameState frame) async {
    container.listen(gameStateFeedProvider(_gameId), (_, _) {});

    // The feed subscribes only once the lobby record has loaded.
    await _settle();
    repository.frames.add(frame);

    return container.read(gameStateFeedProvider(_gameId).future);
  }

  GameState? current() => container.read(gameStateFeedProvider(_gameId)).value;

  test(
    'GR-INTER-02: a move frame after a refused command is still applied',
    () async {
      await firstFrame(_snapshot(const [_e4]));

      // Any refused command at the board lands in the same stream as the
      // frames — the info bar's Rematch while an offer is pending, say.
      repository.frames.addError(
        StompException(StompErrorCode.offerAlreadySent, 'Offer has been sent'),
      );
      await _settle();

      repository.frames.add(_moveFrame(_e5));
      await _settle();

      expect(current()?.history.length, 2);
      expect(current()?.fen, startsWith(_fenAfterE5));
    },
  );

  test('the feed keeps applying frames after it is rebuilt', () async {
    await firstFrame(_snapshot(const [_e4]));

    repository.frames.add(_moveFrame(_e5));
    await _settle();

    // The page's Retry button.
    container.invalidate(gameStateFeedProvider(_gameId));
    await _settle();

    repository.frames.add(_moveFrame(_nf3));
    await _settle();

    final state = container.read(gameStateFeedProvider(_gameId));

    expect(state.isLoading, isFalse);
    expect(state.value?.history.length, 3);
    expect(state.value?.history.last.san, 'Nf3');
  });

  test(
    'every settled round refreshes the balance, not only the first',
    () async {
      await firstFrame(_snapshot(const [_e4]));
      await _settle();

      final before = balanceReads;

      repository.frames.add(_settled(1));
      await _settle();

      expect(balanceReads, before + 1);

      // The rematch: a new board on the same page, then its own settlement.
      repository.frames.add(
        GameState(
          id: _gameId,
          receivedAt: DateTime(2026, 9, 16, 17, 41),
          status: .started,
          currentRoundNumber: 2,
        ),
      );
      await _settle();
      repository.frames.add(_settled(2));
      await _settle();

      expect(balanceReads, before + 2);
    },
  );

  test(
    'a staked round that starts re-reads the balance its stake left',
    () async {
      final staked = Game.defaults().copyWith(
        bet: Money.fromNum(10, isoCode: 'USDT'),
      );

      await firstFrame(_settled(1).copyWith(lobbyGame: staked));
      await _settle();

      final before = balanceReads;

      // The rematch escrowed both stakes again (GR-SCORE-08), and the balance in
      // hand still counts this player's as available: the rematch button would
      // go on offering money that is no longer there.
      repository.frames.add(
        GameState(
          id: _gameId,
          receivedAt: DateTime(2026, 9, 16, 17, 41),
          status: .started,
          currentRoundNumber: 2,
        ),
      );
      await _settle();

      expect(balanceReads, before + 1);

      // Once per round: the frames that follow move no money.
      repository.frames.add(
        GameState(
          id: _gameId,
          receivedAt: DateTime(2026, 9, 16, 17, 42),
          status: .inProgress,
          currentRoundNumber: 2,
          currentSide: .black,
          lastMove: _e4,
        ),
      );
      await _settle();

      expect(balanceReads, before + 1);
    },
  );

  test(
    'GR-ROUND-07: a frame from a round the board has already left is dropped',
    () async {
      await firstFrame(_snapshot(const [_e4]));
      repository.frames.add(_moveFrame(_e5));
      await _settle();

      // The rematch: round 2 opens on the same page.
      repository.frames.add(
        GameState(
          id: _gameId,
          receivedAt: DateTime(2026, 9, 21, 11, 30),
          status: .started,
          currentRoundNumber: 2,
          currentSide: .white,
        ),
      );
      await _settle();
      repository.frames.add(
        _moveFrame(_e4).copyWith(currentRoundNumber: 2, currentSide: .black),
      );
      await _settle();

      expect(current()?.currentRoundNumber, 2);
      expect(current()?.history.length, 1);

      // Round 1's last evaluation frame, published while the board was still
      // round 1 and delivered after round 2's frames overtook it — the e2e
      // scenario met one. It says the round is over; it is not news.
      repository.frames.add(
        GameState(
          id: _gameId,
          receivedAt: DateTime(2026, 9, 21, 11, 31),
          status: .resigned,
          currentRoundNumber: 1,
          winnerSide: .white,
          conclusionReason: .resignation,
          lastMove: _e5,
          evaluation: const PositionEvaluation(cp: 51),
        ),
      );
      await _settle();

      expect(current()?.currentRoundNumber, 2);
      expect(current()?.status, GameStatus.inProgress);
      expect(current()?.winnerSide, isNull);
      expect(current()?.conclusionReason, isNull);
      expect(current()?.history.length, 1);
    },
  );

  test(
    'GR-FRAME-04: a snapshot with more moves than the board replays the missing plies',
    () async {
      await firstFrame(_snapshot(const [_e4]));

      // The client was away for one move (a reconnect) and the SUBSCRIBE
      // snapshot carries both plies; only the last move alone could not tell
      // the board what it missed.
      repository.frames.add(_snapshot(const [_e4, _e5, _nf3]));
      await _settle();

      expect(current()?.history.length, 3);
      expect(current()?.history.map((m) => m.san), ['e4', 'e5', 'Nf3']);
    },
  );
}
