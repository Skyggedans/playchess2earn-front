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

part 'game.g.dart';

@riverpod
GameRepository gameRepository(GameRepositoryRef ref, String gameId) =>
    GameRepository(ref, gameId);

@riverpod
Raw<Stream<GameState>> gameStateUpdates(
  GameStateUpdatesRef ref,
  String gameId,
) {
  final gameStateChannel = ref.watch(gameStateChannelProvider(gameId));

  return gameStateChannel.stream.map(
    (frame) {
      final gameStateModelJson =
          jsonDecode(frame.body!) as Map<String, dynamic>;
      final gameStateModel = GameStateModel.fromJson(gameStateModelJson);
      final gameState = gameStateModel.toEntity();

      return gameState;
    },
  ).asBroadcastStream();
}

@riverpod
Raw<Future<bishop.Game>> bishopGame(
  BishopGameRef ref,
  String gameId,
) async {
  final game = await ref.watch(gameByIdProvider(gameId).future);

  return bishop.Game(
    variant: _mapGameVariantToVariant(game.variant),
  );
}

@riverpod
class GameController extends _$GameController {
  Future<void> cancelDraw() async {
    (await _getGameRepo()).cancelDraw();
  }

  Future<void> cancelGame() async {
    (await _getGameRepo()).cancelGame();
  }

  Future<void> cancelRevertMove() async {
    (await _getGameRepo()).cancelRevertMove();
  }

  Future<void> confirmDraw() async {
    (await _getGameRepo()).confirmDraw();
  }

  Future<void> confirmRevertMove() async {
    (await _getGameRepo()).confirmRevertMove();
  }

  Future<void> giveUp() async {
    (await _getGameRepo()).giveUp();
  }

  Future<void> move(
    String from,
    String to,
    String uci, {
    Piece? promotion,
  }) async {
    final bishopGame = await ref.read(bishopGameProvider(gameId));
    final bishopMove = bishopGame.getMove(uci);

    (await _getGameRepo()).move(
      from,
      to,
      uci,
      san: bishopMove != null ? bishopGame.toSan(bishopMove) : null,
      promotion: promotion,
    );
  }

  Future<void> offerDraw() async {
    (await _getGameRepo()).offerDraw();
  }

  Future<void> offerRevertMove() async {
    (await _getGameRepo()).offerRevertMove();
  }

  IMap<Piece, int> _getCapturedPieces(bishop.Game game) => game.state
      .capturedPieces()
      .map((symbol, count) => MapEntry(_mapPieceSymbolToPiece(symbol), count))
      .lock;

  Future<GameRepository> _getGameRepo() async {
    final previousState = await future;

    return ref.read(gameRepositoryProvider(previousState.id!));
  }

  IList<Move> _getHistory(bishop.Game game) => IterableZip([
        game.moveHistory,
        game.moveHistorySan,
        game.moveHistoryAlgebraic,
      ])
          .map(
            (parts) {
              final (move, moveSan, moveAlgebraic) = (
                cast<bishop.Move>(parts[0]),
                cast<String>(parts[1]),
                cast<String>(parts[2]),
              );

              return Move(
                from: game.size.squareName(move.from),
                to: game.size.squareName(move.to),
                san: moveSan,
                uci: moveAlgebraic,
              );
            },
          )
          .toList()
          .lock;

  IMap<String, ISet<String>> _getLegalMoves(bishop.Game game) =>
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

  @override
  Stream<GameState> build(String gameId) {
    final gameStateUpdates = ref.watch(gameStateUpdatesProvider(gameId));
    final bishopGameAsync = ref.watch(bishopGameProvider(gameId));

    return gameStateUpdates.asyncMap((gameState) async {
      final bishopGame = await bishopGameAsync;
      GameState newState;

      if (state.hasValue) {
        final previousState = state.requireValue;

        if (gameState.lastMove != null) {
          _loadMove(bishopGame, gameState.lastMove!);
        }

        newState = previousState.copyWith(
          receivedAt: gameState.receivedAt,
          currentSide: gameState.currentSide,
          fen: bishopGame.fen,
          winnerSide: gameState.winnerSide,
          blackPlayerTime: gameState.blackPlayerTime,
          whitePlayerTime: gameState.whitePlayerTime,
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
            mySide: mySide,
          );
        }
      }

      ref
          .read(bishopNavigatorProvider(gameId).notifier)
          .handleGameUpdated(bishopGame);

      newState = newState.copyWith(
        legalMoves: _getLegalMoves(bishopGame),
        capturedPieces: _getCapturedPieces(bishopGame),
        history: _getHistory(bishopGame),
        inCheck: bishopGame.inCheck,
      );

      return newState;
    });
  }
}

@riverpod
class BishopNavigator extends _$BishopNavigator {
  void handleGameUpdated(bishop.Game game) {
    state = bishop.GameNavigator(game: game);
  }

  @override
  bishop.GameNavigator build(String gameId) {
    return bishop.GameNavigator();
  }
}

@riverpod
class GameNavigationController extends _$GameNavigationController {
  Future<bishop.Game> get bishopGame => ref.read(bishopGameProvider(gameId))!;
  bishop.GameNavigator get bishopNavigator =>
      ref.read(bishopNavigatorProvider(gameId));

  AsyncValue<GameState> get gameState =>
      ref.read(gameControllerProvider(gameId));

  Future<void> go(int index) async {
    final bishopState = bishopNavigator.go(index, emit: false).gameState;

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
    final gameState = await ref.read(gameControllerProvider(gameId).future);

    return gameState.copyWith(
      fen: bishopState.fen(bishopGame),
    );
  }

  @override
  Stream<GameState> build(String gameId) async* {
    final initialGameState = await _updateGameStateWithBishopState(
        await bishopGame, bishopNavigator.current.gameState);

    yield initialGameState;
  }
}

// @riverpod
// Stream<GameState> gameState(GameStateRef ref, String gameId) {
//   final gameStateAsync = ref.watch(gameControllerProvider(gameId));
//   final gameStateFromHistoryAsync =
//       ref.watch(gameNavigationControllerProvider(gameId));

//   return gameStateAsync;
// }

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
