import 'dart:convert';

import 'package:playchess2earn/src/entities/entities.dart';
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
  );
}

@riverpod
class GameController extends _$GameController {
  Future<void> move(String from, String to) async {
    (await _getGameRepo()).move(from, to);
  }

  Future<void> giveUp() async {
    (await _getGameRepo()).giveUp();
  }

  Future<void> cancelGame() async {
    (await _getGameRepo()).cancelGame();
  }

  Future<void> offerDraw() async {
    (await _getGameRepo()).offerDraw();
  }

  Future<void> offerRevertMove() async {
    (await _getGameRepo()).offerRevertMove();
  }

  Future<void> confirmDraw() async {
    (await _getGameRepo()).confirmDraw();
  }

  Future<void> confirmRevertMove() async {
    (await _getGameRepo()).confirmRevertMove();
  }

  Future<void> cancelDraw() async {
    (await _getGameRepo()).cancelDraw();
  }

  Future<void> cancelRevertMove() async {
    (await _getGameRepo()).cancelRevertMove();
  }

  Future<GameRepository> _getGameRepo() async {
    final previousState = await future;

    return ref.read(gameRepositoryProvider(previousState.id!));
  }

  @override
  Stream<GameState> build(String gameId) {
    final gameStateUpdates = ref.watch(gameStateUpdatesProvider(gameId));

    return gameStateUpdates.asyncMap(
      (gameState) async {
        if (state != const AsyncLoading<GameState>()) {
          final previousState = await future;

          return previousState.copyWith(
            currentSide: gameState.currentSide,
            fen: gameState.fen,
            winnerSide: gameState.winnerSide,
            timeBlackPlayer: gameState.timeBlackPlayer,
            timeWhitePlayer: gameState.timeWhitePlayer,
          );
        } else {
          return gameState;
        }
      },
    );
  }
}
