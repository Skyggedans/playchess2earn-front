import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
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
      data: (gameState) {
        // Before the game starts the per-side nicknames aren't populated yet —
        // only the lobby holds the seated player. Falling back to it keeps my
        // own tile rendered normally and leaves only the empty opponent seat
        // as the waiting placeholder.
        final whiteNickname =
            gameState.whitePlayerNickname ??
            gameState.lobbyGame?.whitePlayer?.nickname;

        final blackNickname =
            gameState.blackPlayerNickname ??
            gameState.lobbyGame?.blackPlayer?.nickname;

        return RecordingVideoView(
          key: ValueKey('$_gameId-${gameState.currentRoundNumber}'),
          gameId: _gameId,
          recordable: gameState.lobbyGame?.recordable == true,
          whiteNickname: whiteNickname,
          blackNickname: blackNickname,
          ownNickname: gameState.isSpectator
              ? null
              : switch (gameState.ownSide) {
                  .white => whiteNickname,
                  .black => blackNickname,
                  null => null,
                },
          isSpectator: gameState.isSpectator,
          connect: canJoinRecordingRoom(gameState.status),
          isRecording: isBeingRecorded(gameState),
        );
      },
      orElse: () => const RecordingVideoView.loading(),
    );
  }
}

/// Whether the client may join this game's LiveKit room.
///
/// Not the same question as [isBeingRecorded], though the two used to share one
/// boolean: joining is about whether a room exists to join, recording is about
/// whether egress is running. Feeding the REC indicator from this one lights it
/// up over a game nobody is writing down.
bool canJoinRecordingRoom(GameStatus? status) {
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

/// Whether egress is actually writing this game down.
bool isBeingRecorded(GameState gameState) =>
    gameState.status?.isLive == true && gameState.lobbyGame?.recordable == true;
