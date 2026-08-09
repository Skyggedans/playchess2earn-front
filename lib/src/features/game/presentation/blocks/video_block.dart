import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';

/// The game-page video block: reads the live game state and feeds the
/// recording feature's [RecordingVideoView]. All LiveKit/recording concerns
/// stay inside the recording feature — this block is the thin adapter that
/// maps game state onto the view's inputs.
class VideoBlock extends ConsumerWidget {
  const VideoBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(_gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) => RecordingVideoView(
        key: ValueKey('$_gameId-${gameState.currentRoundNumber}'),
        gameId: _gameId,
        recordable: gameState.lobbyGame?.recordable == true,
        // Before the game starts the per-side nicknames aren't populated yet —
        // only the lobby holds the seated player. Falling back to it keeps my
        // own tile rendered normally and leaves only the empty opponent seat as
        // the waiting placeholder.
        whiteNickname:
            gameState.whitePlayerNickname ??
            gameState.lobbyGame?.whitePlayer?.nickname,
        blackNickname:
            gameState.blackPlayerNickname ??
            gameState.lobbyGame?.blackPlayer?.nickname,
        isSpectator: gameState.isSpectator,
        connect: _canJoinRecordingRoom(gameState.status),
      ),
      orElse: () => const RecordingVideoView.loading(),
    );
  }

  bool _canJoinRecordingRoom(GameStatus? status) {
    return !const <GameStatus?>[
      null,
      .aborted,
      .drawn,
      .finished,
      .forfeited,
      .resigned,
      .timedOut,
      .waitingForOpponent,
    ].contains(status);
  }
}
