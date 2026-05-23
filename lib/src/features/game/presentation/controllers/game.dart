import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:stream_transform/stream_transform.dart';

part 'game.g.dart';

typedef _GameStates = ({GameState? prev, GameState next});

@riverpod
Future<Game> gameById(Ref ref, String gameId) async {
  final gameRepository = ref.watch(gameRepositoryProvider(gameId));

  return await gameRepository.getById(gameId);
}

@riverpod
class GameStateFeed extends _$GameStateFeed {
  @override
  Stream<GameState> build(String gameId) async* {
    // Load the lobby game eagerly on page open. The Bishop game needs this
    // data, and waiting for the first websocket state before fetching it makes
    // the page fragile when the initial websocket event is delayed.
    await ref.watch(gameByIdProvider(gameId).future);

    final gameRepository = ref.watch(gameRepositoryProvider(gameId));
    final applyMoveOrUndo = ref.read(applyMoveOrUndoToBishopUseCaseProvider);
    final mergeUpdate = ref.read(mergeGameStateUpdateUseCaseProvider);
    final enrichFromBishop = ref.read(enrichGameStateFromBishopUseCaseProvider);
    final assignPlayerSide = ref.read(assignPlayerSideUseCaseProvider);

    ref.listen(authControllerProvider, (_, next) {
      final currentState = state.value;

      if (next.hasValue && currentState != null) {
        state = AsyncData(assignPlayerSide(currentState, next.value));
      }
    });

    yield* gameRepository.watchState().asyncMap((gameState) async {
      final bishopGame = await ref.watch(
        bishopGameProvider(gameId, gameState.timesPlayed),
      );
      GameState newState;

      if (state != const AsyncLoading<GameState>()) {
        // At least one GameState has been received
        final previousState = await future;

        applyMoveOrUndo(
          bishopGame: bishopGame,
          incoming: gameState,
          previous: previousState,
        );

        newState = mergeUpdate(previous: previousState, incoming: gameState);
      } else {
        // No GameState has been received yet, starting the game from scratch
        for (final move in gameState.moves) {
          applyMoveOrUndo.loadMove(bishopGame, move);
        }

        newState = gameState;
      }

      ref
          .read(bishopNavigatorProvider(gameId).notifier)
          .handleGameUpdated(bishopGame);

      newState = enrichFromBishop(state: newState, bishopGame: bishopGame);

      final authUser = await ref.read(authControllerProvider.future);

      newState = assignPlayerSide(newState, authUser);

      return newState;
    });
  }
}

@riverpod
Raw<Future<bishop.Game>> bishopGame(Ref ref, String gameId, int time) async {
  final game = await ref.watch(gameByIdProvider(gameId).future);

  return bishop.Game(
    variant: mapGameVariantToBishopVariant(game.variant),
    zobristSeed: bishop.Bishop.defaultSeed + time,
  );
}

@riverpod
class GameController extends _$GameController {
  GameCommandRepository get _gameRepo =>
      ref.read(gameCommandRepositoryProvider(gameId));

  void abort() {
    _gameRepo.abort();
  }

  void acceptDraw() {
    _gameRepo.acceptDraw();
  }

  void acceptRematch() {
    _gameRepo.acceptRematch();
  }

  void acceptRevertMove() {
    _gameRepo.acceptRevertMove();
  }

  void declineDraw() {
    _gameRepo.declineDraw();
  }

  void declineRematch() {
    _gameRepo.declineRematch();
  }

  void declineRevertMove() {
    _gameRepo.declineRevertMove();
  }

  void giveUp() {
    _gameRepo.giveUp();
  }

  Future<void> move(
    String from,
    String to,
    String uci, {
    Piece? promotion,
    bool? isDrop,
  }) async {
    _gameRepo.move(from, to, uci, promotion: promotion, isDrop: isDrop);
  }

  void offerDraw() {
    _gameRepo.offerDraw();
  }

  void offerRematch() {
    _gameRepo.offerRematch();
  }

  void offerRevertMove() {
    _gameRepo.offerRevertMove();
  }

  void resign() {
    _gameRepo.giveUp();
  }

  @override
  Stream<GameState> build(String gameId) async* {
    final controller = StreamController<GameState>();

    ref.listen(gameStateFeedProvider(gameId), (prev, next) {
      if (next.hasValue) {
        controller.sink.add(next.requireValue);
      }
    });

    ref.onDispose(() => controller.close());

    yield* controller.stream;
  }
}

@riverpod
class BishopNavigator extends _$BishopNavigator {
  void handleGameUpdated(bishop.Game game) {
    state = bishop.GameNavigator(game: game, startAtEnd: true);
  }

  @override
  bishop.GameNavigator build(String gameId) {
    return bishop.GameNavigator();
  }
}

@riverpod
class GameHistoryController extends _$GameHistoryController {
  bishop.GameNavigator get bishopNavigator =>
      ref.read(bishopNavigatorProvider(gameId));

  Future<void> first() async {
    final bishopState = bishopNavigator.go(0, emit: false).gameState;

    state = await AsyncValue.guard(
      () async => await _recreateGameStateFromBishopState(bishopState),
    );
  }

  Future<void> go(int index) async {
    final bishopState = bishopNavigator.go(index, emit: false).gameState;

    state = await AsyncValue.guard(
      () async => await _recreateGameStateFromBishopState(bishopState),
    );
  }

  Future<void> last() async {
    final bishopState = bishopNavigator
        .go(bishopNavigator.mainLine.length, emit: false)
        .gameState;

    state = await AsyncValue.guard(
      () async => await _recreateGameStateFromBishopState(bishopState),
    );
  }

  Future<void> next() async {
    final bishopState = bishopNavigator.next(emit: false)?.gameState;

    if (bishopState != null) {
      state = await AsyncValue.guard(
        () async => await _recreateGameStateFromBishopState(bishopState),
      );
    }
  }

  Future<void> previous() async {
    final bishopState = bishopNavigator.previous(emit: false)?.gameState;

    if (bishopState != null) {
      state = await AsyncValue.guard(
        () async => await _recreateGameStateFromBishopState(bishopState),
      );
    }
  }

  Future<GameState> _recreateGameStateFromBishopState(
    bishop.BishopState bishopState,
  ) async {
    final gameState = await ref.read(gameStateFeedProvider(gameId).future);
    final bishopGame = await ref.read(
      bishopGameProvider(gameId, gameState.timesPlayed),
    );

    return ref
        .read(buildGameStateFromBishopStateUseCaseProvider)
        .call(
          base: gameState,
          bishopState: bishopState,
          bishopGame: bishopGame,
        );
  }

  @override
  Stream<GameState> build(String gameId) async* {
    ref.listen(bishopNavigatorProvider(gameId), (prev, next) async {
      if (prev?.index == (prev?.mainLine.length ?? 0) - 1) {
        state = await AsyncValue.guard(
          () async =>
              await _recreateGameStateFromBishopState(next.current.gameState),
        );
      }
    });
  }
}

@riverpod
class GameStateSwitcher extends _$GameStateSwitcher {
  @override
  Stream<GameState> build(String gameId) async* {
    final feedStreamController = StreamController<_GameStates>();
    final historyStreamController = StreamController<_GameStates>();

    ref.listen(gameStateFeedProvider(gameId), (prev, next) {
      if (next.hasValue) {
        feedStreamController.sink.add((
          prev: prev?.value,
          next: next.requireValue,
        ));
      }
    });

    ref.listen(gameHistoryControllerProvider(gameId), (prev, next) {
      if (next.hasValue) {
        historyStreamController.sink.add((
          prev: prev?.value,
          next: next.requireValue,
        ));
      }
    });

    ref.onDispose(() {
      feedStreamController.close();
      historyStreamController.close();
    });

    yield* feedStreamController.stream.combineLatest(
      historyStreamController.stream,
      (feedGameStates, historyGameStates) {
        if (feedGameStates.next.lastMove != null) {
          if (feedGameStates.next.lastMove!.number ==
              historyGameStates.next.lastMove?.number) {
            return feedGameStates.next;
          } else {
            return historyGameStates.next;
          }
        } else {
          return feedGameStates.next;
        }
      },
    );
  }
}
