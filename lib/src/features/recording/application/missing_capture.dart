import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/src/features/recording/application/player_media.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'missing_capture.g.dart';

/// What [participant] is not publishing live, or nothing while the room is not
/// joined or its publish is still in flight. Pure, so it is tested without a
/// room.
@visibleForTesting
Set<CaptureSource> missingCaptureOf(
  LocalParticipant? participant, {
  required bool isJoined,
  required bool isConnecting,
  required bool isScreenCapable,
}) {
  if (participant == null || !isJoined || isConnecting) return const {};

  final gaps = captureGapsOf(participant, isScreenCapable: isScreenCapable);

  return {...gaps.unpublished, ...gaps.muted};
}

/// What this client sees itself not sharing in a Full game — the early half of
/// a lapse, before the server's countdown (GR-PRES-17) reaches it.
///
/// Never the lapse itself: the server decides that from the room, and a client
/// that judged its own would be trusted to report its own cheating. This only
/// lets the player be asked sooner — after a reload, or in a rematch round's
/// new room, nothing is held and the room publishes the camera and the
/// microphone alone.
@riverpod
class MissingCapture extends _$MissingCapture {
  /// The required sources this player is not publishing live: captureGapsOf's
  /// unpublished ∪ muted. Empty while the room is not connected or still
  /// connecting (its publish is in flight), and with no local participant.
  /// Listens to the room (a ChangeNotifier) and sets state only when the set
  /// changes; the listener is removed in ref.onDispose.
  @override
  Set<CaptureSource> build(String gameId) {
    final roomState = ref.watch(recordingRoomProvider(gameId));
    final isScreenCapable = ref.watch(isScreenCaptureSupportedProvider);
    final room = roomState.room;

    Set<CaptureSource> read() => missingCaptureOf(
      room.localParticipant,
      isJoined: room.connectionState == livekit.ConnectionState.connected,
      isConnecting: roomState.isConnecting,
      isScreenCapable: isScreenCapable,
    );

    // Every room event notifies, a remote participant's included: most of
    // them change nothing here, and a set equal to the last is no news.
    void update() {
      final next = read();

      if (!const SetEquality<CaptureSource>().equals(next, state)) {
        state = next;
      }
    }

    room.addListener(update);
    ref.onDispose(() => room.removeListener(update));

    return read();
  }
}
