import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';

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

    final track =
        participant?.videoTrackPublications
                .where(
                  (publication) => publication.source == TrackSource.camera,
                )
                .firstOrNull
                ?.track
            as VideoTrack?;

    final hasVideo = track != null && !track.muted;

    return Container(
      width: size,
      height: size,
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navyVideoTile,
        border: Border.all(color: Palette.lineStrong),
        borderRadius: BorderRadius.circular(9),
      ),
      child: hidden
          ? Center(
              child: Icon(
                Icons.visibility_off_outlined,
                size: size * 0.42,
                color: Palette.inkFaint,
              ),
            )
          : hasVideo
          ? VideoTrackRenderer(track)
          : Center(
              child: SizedBox(
                width: size * 0.4,
                height: size * 0.4,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Palette.inkDim,
                ),
              ),
            ),
    );
  }
}
