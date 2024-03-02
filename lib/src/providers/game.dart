import 'dart:async';
import 'dart:convert';

import 'package:bishop/bishop.dart' as bishop;
import 'package:collection/collection.dart';
import 'package:dot_cast/dot_cast.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/bishop/bishop.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:stream_transform/stream_transform.dart';

part 'game.g.dart';

typedef _GameStates = ({GameState? prev, GameState next});

@riverpod
GameRepository gameRepository(GameRepositoryRef ref, String gameId) =>
    GameRepository(ref, gameId);

@riverpod
class GameStateFeed extends _$GameStateFeed {
  IList<Move> _getHistoryFromBishop(bishop.Game bishopGame) {
    final statesWithMoves =
        bishopGame.history.where((state) => state.move != null).toList();

    return IterableZip([
      statesWithMoves,
      bishopGame.moveHistorySan,
      bishopGame.moveHistoryAlgebraic,
    ])
        .mapIndexed(
          (index, parts) {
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
          },
        )
        .toList()
        .lock;
  }

  IMap<String, ISet<String>> _getLegalMovesFromBishop(bishop.Game game) =>
      game.algebraicMoves().fold(IMap(), (map, move) {
        final fromSquare = move.substring(0, 2);
        final toSquare = move.substring(2, 4);

        return map
            .putIfAbsent(
              fromSquare,
              () => ISet(),
            )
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

  @override
  Stream<GameState> build(String gameId) async* {
    final gameStateChannel = ref.watch(gameStateChannelProvider(gameId));
    final bishopGameAsync = ref.watch(bishopGameProvider(gameId));

    yield* gameStateChannel.stream.map(
      (frame) {
        final gameStateModelJson =
            jsonDecode(frame.body!) as Map<String, dynamic>;
        final gameStateModel = GameStateModel.fromJson(gameStateModelJson);
        final gameState = gameStateModel.toEntity();

        return gameState;
      },
    ).asyncMap((gameState) async {
      final bishopGame = await bishopGameAsync;
      GameState newState;

      if (state != const AsyncLoading<GameState>()) {
        final previousState = await future;

        if (gameState.lastMove != null) {
          _loadMove(bishopGame, gameState.lastMove!);
        }

        newState = previousState.copyWith(
          bets: gameState.bets,
          blackPlayerTime: gameState.blackPlayerTime,
          currentSide: gameState.currentSide,
          halfMoves: gameState.halfMoves,
          fen: bishopGame.fen,
          fullMoves: gameState.fullMoves,
          lastMove: gameState.lastMove,
          offerNickname: gameState.offerNickname,
          receivedAt: gameState.receivedAt,
          status: gameState.status,
          viewers: gameState.viewers,
          whitePlayerTime: gameState.whitePlayerTime,
          winnerSide: gameState.winnerSide,
        );
      } else {
        final authUser = await ref.read(authControllerProvider.future);

        for (final move in gameState.moves) {
          _loadMove(bishopGame, move);
        }

        newState = gameState.copyWith(
          fen: bishopGame.fen,
        );

        if (authUser != null &&
            [
              gameState.blackPlayerNickname,
              gameState.whitePlayerNickname,
            ].contains(authUser.nickname)) {
          final mySide = gameState.blackPlayerNickname == authUser.nickname
              ? GameSide.black
              : GameSide.white;

          newState = newState.copyWith(
            isSpectator: false,
            ownSide: mySide,
          );
        }
      }

      ref
          .read(bishopNavigatorProvider(gameId).notifier)
          .handleGameUpdated(bishopGame);

      newState = newState.copyWith(
        capturedPieces: _getCapturedPiecesFromBishop(bishopGame.state),
        checkmate: bishopGame.checkmate,
        history: _getHistoryFromBishop(bishopGame),
        inCheck: bishopGame.inCheck,
        lastMove: newState.lastMove?.copyWith(
          number: bishopGame.state.fullMoves + bishopGame.state.moveNumber - 1,
        ),
        legalMoves: _getLegalMovesFromBishop(bishopGame),
        fullMoves: bishopGame.state.fullMoves,
        halfMoves: bishopGame.state.halfMoves,
        stalemate: bishopGame.stalemate,
      );

      return newState;
    });
  }
}

@riverpod
Raw<Future<bishop.Game>> bishopGame(
  BishopGameRef ref,
  String gameId,
) async {
  final game = await ref.watch(gameByIdProvider(gameId).future);

  return bishop.Game(variant: _mapGameVariantToVariant(game.variant));
}

@riverpod
class GameController extends _$GameController {
  GameRepository get _gameRepo => ref.read(gameRepositoryProvider(gameId));

  void cancelDraw() {
    _gameRepo.cancelDraw();
  }

  void cancelGame() {
    _gameRepo.cancelGame();
  }

  void cancelRevertMove() {
    _gameRepo.cancelRevertMove();
  }

  void confirmDraw() {
    _gameRepo.confirmDraw();
  }

  void confirmRevertMove() {
    _gameRepo.confirmRevertMove();
  }

  void giveUp() {
    _gameRepo.giveUp();
  }

  Future<void> move(
    String from,
    String to,
    String uci, {
    Piece? promotion,
  }) async {
    final bishopGame = await ref.read(bishopGameProvider(gameId));
    final bishopMove = bishopGame.getMove(uci);

    _gameRepo.move(
      from,
      to,
      uci,
      san: bishopMove != null ? bishopGame.toSan(bishopMove) : null,
      promotion: promotion,
    );
  }

  void offerDraw() {
    _gameRepo.offerDraw();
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
  Future<bishop.Game> get bishopGame => ref.read(bishopGameProvider(gameId))!;
  bishop.GameNavigator get bishopNavigator =>
      ref.read(bishopNavigatorProvider(gameId));

  Future<void> first() async {
    final bishopState = bishopNavigator.go(0, emit: false).gameState;

    state = await AsyncValue.guard(
      () async =>
          await _updateGameStateWithBishopState(await bishopGame, bishopState),
    );
  }

  Future<void> go(int index) async {
    final bishopState = bishopNavigator.go(index, emit: false).gameState;

    state = await AsyncValue.guard(
      () async =>
          await _updateGameStateWithBishopState(await bishopGame, bishopState),
    );
  }

  Future<void> last() async {
    final bishopState = bishopNavigator
        .go(bishopNavigator.mainLine.length, emit: false)
        .gameState;

    state = await AsyncValue.guard(
      () async =>
          await _updateGameStateWithBishopState(await bishopGame, bishopState),
    );
  }

  Future<void> next() async {
    final bishopState = bishopNavigator.next(emit: false)?.gameState;

    if (bishopState != null) {
      state = await AsyncValue.guard(
        () async => await _updateGameStateWithBishopState(
            await bishopGame, bishopState),
      );
    }
  }

  Future<void> previous() async {
    final bishopState = bishopNavigator.previous(emit: false)?.gameState;

    if (bishopState != null) {
      state = await AsyncValue.guard(
        () async => await _updateGameStateWithBishopState(
            await bishopGame, bishopState),
      );
    }
  }

  Future<GameState> _updateGameStateWithBishopState(
      bishop.Game bishopGame, bishop.BishopState bishopState) async {
    final gameState = await ref.read(gameStateFeedProvider(gameId).future);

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
          () async => await _updateGameStateWithBishopState(
              await bishopGame, next.current.gameState),
        );
      }
    });

    final initialGameState = await _updateGameStateWithBishopState(
      await bishopGame,
      bishopNavigator.current.gameState,
    );

    yield initialGameState;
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
        feedStreamController.sink
            .add((prev: prev?.value, next: next.requireValue));
      }
    });

    ref.listen(gameHistoryControllerProvider(gameId), (prev, next) {
      if (next.hasValue) {
        historyStreamController.sink
            .add((prev: prev?.value, next: next.requireValue));
      }
    });

    ref.onDispose(() {
      feedStreamController.close();
      historyStreamController.close();
    });

    yield* feedStreamController.stream.combineLatest(
        historyStreamController.stream, (feedGameStates, historyGameStates) {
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
    });
  }
}

GameSide _mapColourToGameSide(bishop.Colour turn) => switch (turn) {
      0 => GameSide.white,
      1 => GameSide.black,
      _ => throw ArgumentError('Wrong turn value'),
    };

bishop.Variant _mapGameVariantToVariant(GameVariant gameVariant) =>
    switch (gameVariant) {
      GameVariant.classic => bishop.Variant.standard(),
      GameVariant.chess360 => bishop.CommonVariants.chess960(),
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
        .map((symbol, count) => MapEntry(_mapPieceSymbolToPiece(symbol), count))
        .lock;

Piece _mapPieceSymbolToPiece(String symbol) => switch (symbol) {
      'P' => Piece.whitePawn,
      'R' => Piece.whiteRook,
      'N' => Piece.whiteKnight,
      'B' => Piece.whiteBishop,
      'K' => Piece.whiteKing,
      'Q' => Piece.whiteQueen,
      'p' => Piece.blackPawn,
      'r' => Piece.blackRook,
      'n' => Piece.blackKnight,
      'b' => Piece.blackBishop,
      'k' => Piece.blackKing,
      'q' => Piece.blackQueen,
      _ => throw ArgumentError('Invalid piece symbol'),
    };
