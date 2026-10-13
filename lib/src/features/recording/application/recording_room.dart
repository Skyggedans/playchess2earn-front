import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/video_hidden.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'recording_room.g.dart';

/// A localizable reason a recording connection couldn't be fully established;
/// the presentation maps it to a translated message.
enum RecordingRoomError {
  livekitNotConfigured,
  cameraPermission,
  microphonePermission,
  bothPermissions,
  streamUnavailable,
}

@immutable
class RecordingRoomState {
  const RecordingRoomState({
    required this.room,
    this.isConnecting = false,
    this.error,
  });

  final Room room;
  final bool isConnecting;
  final RecordingRoomError? error;

  RecordingRoomState _copyWith({
    bool? isConnecting,
    RecordingRoomError? error,
    bool clearError = false,
  }) {
    return RecordingRoomState(
      room: room,
      isConnecting: isConnecting ?? this.isConnecting,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Owns the single LiveKit [Room] for a game, shared by every consumer (the
/// video panel and the info-bar tiles) so there is exactly one connection
/// regardless of how many widgets render the feeds. Kept alive while any of
/// them watch it; torn down when the page leaves.
@riverpod
class RecordingRoom extends _$RecordingRoom {
  /// A connect in flight: the token round-trip runs before the room reports
  /// itself as connecting, so the room's own state cannot cover that window.
  bool _isConnecting = false;

  /// Whether the room has been joined and not left since — the only room
  /// there is to drop. A join that fails says so on the way out with
  /// disconnect events of its own (`signalingConnectionFailure`, then
  /// `joinFailure`), and `connect()` already reports the exception those
  /// describe; counting them too would be three rows for one attempt.
  bool _isJoined = false;

  @override
  RecordingRoomState build(String gameId) {
    // Hold the token use case (and its repository + Dio) alive for the
    // notifier's whole lifetime. connect() reads it lazily inside an async
    // flow; without this keep-alive it auto-disposes the instant connect()
    // awaits, cancelling the in-flight token GET — so the room never connects
    // and no video ever appears.
    ref.watch(getRecordingRoomTokenUseCaseProvider);

    final room = Room();

    _isJoined = false;

    // A drop arrives long after build(), maybe as the page is leaving, so the
    // handler holds the sink rather than a ref it might find unmounted.
    final sink = ref.read(clientErrorSinkProvider);

    // What this viewer hears follows their Hide and their mutes, applied again
    // to every audio track as it arrives — each round's room subscribes anew.
    void gateAudio() => _gateAudio(
      room,
      isHidden: ref.read(videoHiddenProvider(gameId)),
      mutedNicknames: ref.read(mutedPlayersProvider(gameId)),
    );

    ref
      ..listen(videoHiddenProvider(gameId), (_, _) => gateAudio())
      ..listen(mutedPlayersProvider(gameId), (_, _) => gateAudio());

    // One subscription for both events: the emitter delivers each one in
    // order, so "joined" is always known before the disconnect it explains.
    final listener = room.createListener()
      ..on<RoomEvent>((event) {
        switch (event) {
          case RoomConnectedEvent():
            _isJoined = true;
          case RoomDisconnectedEvent(:final reason):
            if (!_isJoined) return;

            _isJoined = false;
            _reportUnexpectedDisconnect(sink, reason);
          case TrackSubscribedEvent():
            gateAudio();
        }
      });

    ref.onDispose(() {
      unawaited(listener.dispose());
      unawaited(_disposeRoom(room));
    });

    return RecordingRoomState(room: room);
  }

  /// Connect and (for players) publish camera + mic. Idempotent — the first
  /// caller wins while the room is joined or being joined, so any consumer can
  /// drive it without coordinating. A room the server has since deleted (each
  /// round of a rematch gets its own) reads as disconnected again, and the next
  /// call joins the new one; a once-only latch here left round 2 dark.
  Future<void> connect({required bool isSpectator}) async {
    final room = state.room;

    if (_isConnecting ||
        room.connectionState != livekit.ConnectionState.disconnected) {
      return;
    }

    final url = ref.read(liveKitUrlProvider);

    if (url.isEmpty) {
      state = state._copyWith(error: .livekitNotConfigured);

      return;
    }

    _isConnecting = true;
    state = state._copyWith(isConnecting: true, clearError: true);

    try {
      final token = await ref.read(getRecordingRoomTokenUseCaseProvider)(
        gameId,
      );

      await room.connect(url, token);

      final error = isSpectator ? null : await _publishMedia(room);

      state = state._copyWith(
        isConnecting: false,
        error: error,
        clearError: error == null,
      );
    } catch (error, stack) {
      // A failed attempt leaves the room disconnected, so the next consumer to
      // ask drives a retry rather than the panel staying dark forever.
      state = state._copyWith(isConnecting: false, error: .streamUnavailable);

      // The panel only ever shows "stream unavailable"; without this nobody
      // learns whether the token endpoint or the SFU is the one failing. A
      // refused token (a 4xx) or a fetch cancelled by our own teardown is not
      // news.
      if (!isExpectedClientError(error)) {
        ref
            .read(clientErrorSinkProvider)
            .report(
              ClientErrorReport.fromError(
                .realtime,
                error,
                stack,
                source: 'livekit:connect',
              ),
            );
      }
    } finally {
      _isConnecting = false;
    }
  }

  Future<RecordingRoomError?> _publishMedia(Room room) async {
    final localParticipant = room.localParticipant;

    if (localParticipant == null) {
      return null;
    }

    var isCameraDenied = false;
    var isMicrophoneDenied = false;

    try {
      await localParticipant.setCameraEnabled(true);
    } catch (_) {
      isCameraDenied = true;
    }

    try {
      await localParticipant.setMicrophoneEnabled(true);
    } catch (_) {
      isMicrophoneDenied = true;
    }

    return switch ((isCameraDenied, isMicrophoneDenied)) {
      (true, true) => .bothPermissions,
      (true, false) => .cameraPermission,
      (false, true) => .microphonePermission,
      _ => null,
    };
  }
}

/// Reports a room that went away when nobody here asked it to.
///
/// The server deletes the room at round end (each rematch round gets its
/// own), a second tab of the same player evicts the first, moderation removes
/// a participant, and hanging up is our own doing — all routine, and the next
/// `connect()` rejoins. What remains is the SFU shutting down, the signalling
/// link failing, reconnects running out or a join going wrong, which is what
/// the panel silently shows as a spinner today.
void _reportUnexpectedDisconnect(
  ClientErrorSink sink,
  DisconnectReason? reason,
) {
  if (reason
      case .clientInitiated ||
          .roomDeleted ||
          .duplicateIdentity ||
          .participantRemoved ||
          null) {
    return;
  }

  sink.report(
    ClientErrorReport.fromError(
      .realtime,
      'disconnected: ${reason.name}',
      null,
      source: 'livekit:room',
    ),
  );
}

Future<void> _disposeRoom(Room room) async {
  try {
    await room.disconnect();
  } catch (_) {
    // The server can remove the room before the page is disposed; disconnect is
    // cleanup only, so a timeout must not escape unhandled.
  }

  try {
    await room.dispose();
  } catch (_) {
    // Disposing a partially disconnected room is best-effort cleanup.
  }
}

/// Plays or silences every remote microphone in [room] per
/// [isRemoteAudioAllowed]. Silencing is this subscriber's preference — the
/// server stops forwarding to this viewer alone — so the publisher's track and
/// the recording carry on untouched.
void _gateAudio(
  Room room, {
  required bool isHidden,
  required Set<String> mutedNicknames,
}) {
  for (final participant in room.remoteParticipants.values) {
    final isAllowed = isRemoteAudioAllowed(
      isHidden: isHidden,
      mutedNicknames: mutedNicknames,
      nickname: _participantNickname(participant),
    );

    for (final publication in participant.audioTrackPublications) {
      unawaited(isAllowed ? publication.enable() : publication.disable());
    }
  }
}

/// Finds the [Participant] publishing under [nickname] (local or remote), or
/// null while they haven't joined yet.
Participant? recordingParticipantFor(Room room, String? nickname) {
  if (nickname == null) {
    return null;
  }

  final participants = <Participant>[
    ?room.localParticipant,
    ...room.remoteParticipants.values,
  ];

  return participants.firstWhereOrNull(
    (participant) => _participantNickname(participant) == nickname,
  );
}

String? _participantNickname(Participant participant) {
  final metadata = _participantMetadata(participant)['nickname'];

  if (metadata is String && metadata.isNotEmpty) {
    return metadata;
  }

  if (participant.name.isNotEmpty && participant.name != 'Spectator') {
    return participant.name;
  }

  // Backward compatibility for tokens minted before participant metadata was
  // introduced.
  return participant.identity;
}

Map<String, Object?> _participantMetadata(Participant participant) {
  final metadata = participant.metadata;

  if (metadata == null || metadata.isEmpty) {
    return const {};
  }

  try {
    final decoded = jsonDecode(metadata);

    if (decoded is Map) {
      return decoded.map<String, Object?>(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
  } catch (_) {
    // Malformed metadata is treated as absent.
  }

  return const {};
}
