import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:collection/collection.dart';
import 'package:dot_cast/dot_cast.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/chess/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/lobby/presentation/controllers/lobby.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:stream_transform/stream_transform.dart';

part 'game.g.dart';

typedef _GameStates = ({GameState? prev, GameState next});

@riverpod
GameRepository gameRepository(Ref ref, String gameId) =>
    GameRepository(ref, gameId);

@riverpod
class GameStateFeed extends _$GameStateFeed {
  IList<Move> _getHistoryFromBishop(bishop.Game bishopGame) {
    final statesWithMoves = bishopGame.history
        .where((state) => state.move != null)
        .toList();

    return IterableZip([
          statesWithMoves,
          bishopGame.moveHistorySan,
          bishopGame.moveHistoryAlgebraic,
        ])
        .mapIndexed((index, parts) {
          final (state, moveSan, moveAlgebraic) = (
            cast<bishop.BishopState>(parts[0]),
            cast<String>(parts[1]),
            cast<String>(parts[2]),
          );

          return Move(
            number: state.fullMoves + state.moveNumber - 1,
            from: bishopGame.size.squareName(state.move!.from),
            to: bishopGame.size.squareName(state.move!.to),
            san: moveSan,
            uci: moveAlgebraic,
          );
        })
        .toList()
        .lock;
  }

  IMap<String, ISet<String>> _getLegalMovesFromBishop(bishop.Game game) =>
      game.algebraicMoves().fold(IMap(), (map, move) {
        final fromSquare = move.substring(0, 2);
        final toSquare = move.substring(2, 4);

        return map
            .putIfAbsent(fromSquare, () => ISet())
            .map(
              (from, tos) => from == fromSquare
                  ? MapEntry(from, tos.add(toSquare))
                  : MapEntry(from, tos),
            );
      });

  void _loadMove(bishop.Game bishopGame, Move move) {
    bishop.Move? bishopMove;

    if (move.san != null) {
      bishopMove = bishopGame.getMoveSan(move.san!);
    } else {
      bishopMove = bishopGame.getMove('${move.from}${move.to}'.toLowerCase());
    }

    if (bishopMove != null) {
      bishopGame.makeMove(bishopMove);
    }
  }

  Future<GameState> _updateGameStateWithOwnSide(GameState gameState) async {
    final authUser = await ref.read(authControllerProvider.future);

    if (authUser != null &&
        [
          gameState.blackPlayerNickname,
          gameState.whitePlayerNickname,
        ].contains(authUser.nickname)) {
      final ownSide = gameState.blackPlayerNickname == authUser.nickname
          ? GameSide.black
          : GameSide.white;

      return gameState.copyWith(isSpectator: false, ownSide: ownSide);
    }

    return gameState;
  }

  @override
  Stream<GameState> build(String gameId) async* {
    final gameStateChannel = ref.watch(gameStateChannelProvider(gameId));

    yield* gameStateChannel.stream
        .map((data) {
          final gameStateModel = StompGameStateModel.fromJson(
            data as Map<String, dynamic>,
          );
          final gameState = gameStateModel.toEntity();

          return gameState;
        })
        .asyncMap((gameState) async {
          final bishopGame = await ref.watch(
            bishopGameProvider(gameId, gameState.timesPlayed),
          );
          GameState newState;

          if (state != const AsyncLoading<GameState>()) {
            // At least one GameState has been received
            final previousState = await future;

            if (gameState.status == GameStatus.moveReverted &&
                previousState.lastMove != null &&
                previousState.lastMove!.uci != gameState.lastMove?.uci &&
                bishopGame.canUndo) {
              // Move has been reverted
              bishopGame.undo();
            } else if (gameState.lastMove != null) {
              // Move has been made
              _loadMove(bishopGame, gameState.lastMove!);
            }

            newState = previousState.copyWith(
              bets: gameState.bets,
              currentSide: gameState.currentSide,
              halfMoves: gameState.halfMoves,
              fullMoves: gameState.fullMoves,
              lastMove: gameState.lastMove,
              offerNickname: gameState.offerNickname,
              receivedAt: gameState.receivedAt,
              rematchOffered: gameState.rematchOffered,
              status: gameState.status,
              viewers: gameState.viewers,
              winnerSide: gameState.winnerSide,
            );

            if (previousState.status == GameStatus.waitingForOpponent &&
                gameState.status != GameStatus.waitingForOpponent) {
              newState = newState.copyWith(
                blackPlayerNickname: gameState.blackPlayerNickname,
                lobbyGame: gameState.lobbyGame,
                whitePlayerNickname: gameState.whitePlayerNickname,
              );
            }

            if (previousState.blackPlayerTime != gameState.blackPlayerTime ||
                previousState.whitePlayerTime != gameState.whitePlayerTime) {
              newState = newState.copyWith(
                blackPlayerTime: gameState.blackPlayerTime,
                whitePlayerTime: gameState.whitePlayerTime,
                timersUpdatedAt: DateTime.now(),
              );
            }
          } else {
            // No GameState has been received yet, starting the game from scratch
            for (final move in gameState.moves) {
              _loadMove(bishopGame, move);
            }

            newState = gameState;
          }

          ref
              .read(bishopNavigatorProvider(gameId).notifier)
              .handleGameUpdated(bishopGame);

          newState = newState.copyWith(
            capturedPieces: _getCapturedPiecesFromBishop(bishopGame.state),
            checkmate: bishopGame.checkmate,
            fen: bishopGame.fen,
            history: _getHistoryFromBishop(bishopGame),
            inCheck: bishopGame.inCheck,
            lastMove: newState.lastMove?.copyWith(
              number:
                  bishopGame.state.fullMoves + bishopGame.state.moveNumber - 1,
            ),
            legalMoves: _getLegalMovesFromBishop(bishopGame),
            fullMoves: bishopGame.state.fullMoves,
            halfMoves: bishopGame.state.halfMoves,
            stalemate: bishopGame.stalemate,
          );

          newState = await _updateGameStateWithOwnSide(newState);

          return newState;
        });
  }
}

@riverpod
Raw<Future<bishop.Game>> bishopGame(Ref ref, String gameId, int time) async {
  final game = await ref.watch(gameByIdProvider(gameId).future);

  return bishop.Game(
    variant: _mapGameVariantToBishopVariant(game.variant),
    zobristSeed: bishop.Bishop.defaultSeed + time,
  );
}

@riverpod
class GameController extends _$GameController {
  GameRepository get _gameRepo => ref.read(gameRepositoryProvider(gameId));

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

    return GameState(
      id: gameState.id,
      capturedPieces: _getCapturedPiecesFromBishop(bishopState),
      currentSide: _mapColourToGameSide(bishopState.turn),
      fen: bishopState.fen(bishopGame),
      fullMoves: bishopState.fullMoves,
      halfMoves: bishopState.halfMoves,
      inCheck: bishopState.meta?.inCheck[bishopState.turn] ?? false,
      lastMove: bishopState.move != null
          ? Move(
              number: bishopState.fullMoves + bishopState.moveNumber - 1,
              from: bishopGame.size.squareName(bishopState.move!.from),
              to: bishopGame.size.squareName(bishopState.move!.to),
            )
          : null,
      lobbyGame: gameState.lobbyGame,
      ownSide: gameState.ownSide,
      receivedAt: DateTime.now(),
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

GameSide _mapColourToGameSide(bishop.Colour turn) => switch (turn) {
  0 => GameSide.white,
  1 => GameSide.black,
  _ => throw ArgumentError('Wrong turn value'),
};

bishop.Variant _mapGameVariantToBishopVariant(GameVariant gameVariant) =>
    switch (gameVariant) {
      GameVariant.classic => bishop.Variant.standard(),
      GameVariant.chess960 => bishop.CommonVariants.chess960(),
      GameVariant.antiChess => bishop.CommonVariants.antichess(),
      GameVariant.atomic => bishop.CommonVariants.atomic(),
      GameVariant.crazyHouse => bishop.CommonVariants.crazyhouse(),
      GameVariant.horde => bishop.CommonVariants.horde(),
      GameVariant.kingOfTheHill => bishop.CommonVariants.kingOfTheHill(),
      GameVariant.racingKings => bishop.CommonVariants.racingKings(),
      GameVariant.threeCheck => bishop.CommonVariants.threeCheck(),
    };

IMap<Piece, int> _getCapturedPiecesFromBishop(bishop.BishopState bishopState) =>
    bishopState
        .capturedPieces()
        .map((symbol, count) => MapEntry(Piece.fromSymbol(symbol), count))
        .lock;
