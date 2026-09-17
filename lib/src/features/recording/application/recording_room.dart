import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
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

  @override
  RecordingRoomState build(String gameId) {
    // Hold the token use case (and its repository + Dio) alive for the
    // notifier's whole lifetime. connect() reads it lazily inside an async
    // flow; without this keep-alive it auto-disposes the instant connect()
    // awaits, cancelling the in-flight token GET — so the room never connects
    // and no video ever appears.
    ref.watch(getRecordingRoomTokenUseCaseProvider);

    final room = Room();

    ref.onDispose(() => unawaited(_disposeRoom(room)));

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

    if (AppConfig.livekiturl.isEmpty) {
      state = state._copyWith(error: .livekitNotConfigured);

      return;
    }

    _isConnecting = true;
    state = state._copyWith(isConnecting: true, clearError: true);

    try {
      final token = await ref.read(getRecordingRoomTokenUseCaseProvider)(
        gameId,
      );

      await room.connect(AppConfig.livekiturl, token);

      final error = isSpectator ? null : await _publishMedia(room);

      state = state._copyWith(
        isConnecting: false,
        error: error,
        clearError: error == null,
      );
    } catch (_) {
      // A failed attempt leaves the room disconnected, so the next consumer to
      // ask drives a retry rather than the panel staying dark forever.
      state = state._copyWith(isConnecting: false, error: .streamUnavailable);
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
