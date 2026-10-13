import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';
import 'package:playchess2earn/src/features/recording/application/player_media.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/application/video_hidden.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/mini_tile_state.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/mini_tile_view.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/player_media_overlay.dart';

/// A compact square camera tile for a single player, used inside the info bar on
/// the compact tiers where the standalone video panel is hidden. It reads the
/// shared room (so there's still one connection) and drives the connection when
/// the game permits it — `connect()` is idempotent, so it composes with the
/// video panel on wider tiers.
class RecordingMiniTile extends HookConsumerWidget {
  const RecordingMiniTile({
    super.key,
    required this.gameId,
    required this.nickname,
    required this.isSpectator,
    required this.isConnectable,
    this.hidden = false,
    this.size = 38,
    this.badgeSize = 14,
    this.isOwn = false,
    this.opponentNickname,
  });

  final String gameId;
  final String? nickname;
  final bool isSpectator;

  /// Whether the game is in a state where joining the recording room is allowed.
  final bool isConnectable;

  /// Hide the feed locally (recording and publishing keep running) — the tile
  /// stays connected but shows a muted placeholder instead of the camera.
  final bool hidden;

  final double size;

  /// The microphone badge's edge.
  final double badgeSize;

  /// Whether this is the viewer's own tile: their own camera opens without a
  /// Mute, and their badge turns red when the opponent muted them.
  final bool isOwn;

  /// The viewer's opponent, on the viewer's own tile — whose "muted you" the
  /// badge shows.
  final String? opponentNickname;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomState = ref.watch(recordingRoomProvider(gameId));
    final room = roomState.room;

    useListenable(room);

    // Ask for the room whenever the game becomes joinable — not once: the
    // server deletes the LiveKit room when a round ends and creates a new one
    // for the rematch, and this tile stays mounted through both. connect() is
    // idempotent, so asking again for a room already joined costs nothing.
    useEffect(() {
      if (!isConnectable) return null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(
            ref
                .read(recordingRoomProvider(gameId).notifier)
                .connect(isSpectator: isSpectator),
          );
        }
      });

      return null;
    }, [isConnectable]);

    final participant = recordingParticipantFor(room, nickname);
    final media = playerMediaOf(participant);
    final track = cameraTrackOf(participant);

    // Red for a microphone that is off, and for sound that does not reach the
    // other side: muted here, or — on the viewer's own tile — by the opponent.
    final isMutedHere = ref.watch(
      mutedPlayersProvider(gameId).select((muted) => muted.contains(nickname)),
    );

    final isMutedByOpponent = switch (opponentNickname) {
      final opponent? => ref.watch(mutedByPeerProvider(gameId, opponent)),
      null => false,
    };

    return MiniTileView(
      state: miniTileStateOf(
        isHidden: hidden,
        isConnecting: roomState.isConnecting,
        hasError: roomState.error != null,
        media: media,
      ),
      name: nickname ?? '',
      size: size,
      badgeSize: badgeSize,
      isMicOn: (media?.isMicOn ?? false) && !isMutedHere && !isMutedByOpponent,
      isSpeaking: media?.isSpeaking ?? false,
      video: track == null ? null : VideoTrackRenderer(track),
      onTap: nickname == null
          ? null
          : () => showPlayerMediaOverlay(
              context,
              gameId: gameId,
              nickname: nickname!,
              canMute: !isSpectator && !isOwn,
            ),
      // Tapping a hidden feed brings both back, as the mockup's tile does.
      onShow: () => ref.read(videoHiddenProvider(gameId).notifier).show(),
    );
  }
}
