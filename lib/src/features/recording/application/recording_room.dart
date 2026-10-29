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
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';
import 'package:playchess2earn/src/features/recording/application/player_media.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/spectator_access.dart';
import 'package:playchess2earn/src/features/recording/application/video_hidden.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/capture_devices_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/restore_capture_use_case.dart';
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

  /// Whether [room] is plainly gone: not joined, and neither being joined nor
  /// reconnecting. A drop the SDK gave up on — the signalling link lost, its
  /// reconnects run out — leaves it so while the game's own socket stays up,
  /// and only another [RecordingRoom.connect] joins it again.
  bool get isDisconnected =>
      !isConnecting &&
      room.connectionState == livekit.ConnectionState.disconnected;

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
///
/// Published tracks belong to LiveKit and are stopped when they are
/// unpublished — when the room disconnects, when a round's room is deleted,
/// or when the page leaves — the capture granted in the click included.
///
/// Who may subscribe to a player's tracks is set here, by the publisher; the
/// recorder is exempt (EG-639 Task 1).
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

  /// Whether this room was joined for a player, who publishes and so decides
  /// who may subscribe; false before the first connect, and for a spectator.
  bool _isPublisher = false;

  /// Checks a player's screen every two seconds once their media is
  /// published (see [dropScreenIfNotWhole]); null before that, and for a
  /// spectator.
  Timer? _screenWatch;

  @override
  RecordingRoomState build(String gameId) {
    // Hold the token use case (and its repository + Dio) alive for the
    // notifier's whole lifetime. connect() reads it lazily inside an async
    // flow; without this keep-alive it auto-disposes the instant connect()
    // awaits, cancelling the in-flight token GET — so the room never connects
    // and no video ever appears.
    ref.watch(getRecordingRoomTokenUseCaseProvider);

    final room = createRoom();

    _isJoined = false;
    _isPublisher = false;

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

    // Who may subscribe to this player's tracks follows their choice for this
    // game, sent again when it flips, when someone joins — the opponent is let
    // in by name — and when the room comes back. A spectator's room limits
    // nobody, and a room not joined has no link to send it on: its connect
    // sets it before the first publish.
    void applySpectatorAccessAgain() {
      final participant = room.localParticipant;

      if (!ref.mounted ||
          !_isPublisher ||
          participant == null ||
          room.connectionState != livekit.ConnectionState.connected) {
        return;
      }

      applySpectatorAccess(
        participant,
        isVisible: ref.read(spectatorAccessProvider(gameId)),
        remoteIdentities: room.remoteParticipants.keys,
      );
    }

    ref
      ..listen(videoHiddenProvider(gameId), (_, _) => gateAudio())
      ..listen(mutedPlayersProvider(gameId), (_, _) => gateAudio())
      ..listen(
        spectatorAccessProvider(gameId),
        (_, _) => applySpectatorAccessAgain(),
      );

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

        if (needsSpectatorAccessAgain(event)) applySpectatorAccessAgain();
      });

    ref.onDispose(() {
      _screenWatch?.cancel();
      _screenWatch = null;
      unawaited(listener.dispose());
      unawaited(_disposeRoom(room));
    });

    return RecordingRoomState(room: room);
  }

  /// The LiveKit room this game's media goes through, made once per build.
  ///
  /// A seam: a test hands in a room that joins nothing, and the rest — the
  /// join, the grant's hand-over, the publish — runs as it does in the app.
  @visibleForTesting
  Room createRoom() => Room();

  /// Connect and, for players, publish the camera, the microphone and the
  /// screen the seating click granted (see [publishPlayerMedia]). Idempotent —
  /// the first caller wins while the room is joined or being joined, so any
  /// consumer can drive it without coordinating. A room the server has since
  /// deleted (each round of a rematch gets its own) reads as disconnected
  /// again, and the next call joins the new one; a once-only latch here left
  /// round 2 dark.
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
    _isPublisher = !isSpectator;
    state = state._copyWith(isConnecting: true, clearError: true);

    try {
      final token = await ref.read(getRecordingRoomTokenUseCaseProvider)(
        gameId,
      );

      await room.connect(url, token);

      final error = isSpectator ? null : await _publishMedia(room);

      // The page left while the room was joining: nobody reads its state.
      if (!ref.mounted) return;

      if (!isSpectator) _watchScreen(room);

      state = state._copyWith(
        isConnecting: false,
        error: error,
        clearError: error == null,
      );
    } catch (error, stack) {
      // The page left mid-join, and its teardown is what cut the join short:
      // nothing to show, and nothing to report.
      if (!ref.mounted) return;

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

  /// Publishes the capture the click that seated this player granted, which
  /// the grant hands over once, or opens the devices when nothing is held,
  /// letting spectators see it only as the player chose for this game.
  ///
  /// A room the page left while it was joining takes nothing: the grant stays
  /// held for the room that comes next. A choice that lands after the publish
  /// reaches the room through [build]'s listener, so the first frame errs on
  /// hidden.
  Future<RecordingRoomError?> _publishMedia(Room room) async {
    final localParticipant = room.localParticipant;

    if (localParticipant == null || !ref.mounted) {
      return null;
    }

    return publishPlayerMedia(
      localParticipant,
      ref.read(captureGrantProvider.notifier).handOver(gameId),
      isVisibleToSpectators: ref.read(spectatorAccessProvider(gameId)),
      remoteIdentities: room.remoteParticipants.keys,
    );
  }

  /// Checks every two seconds, from now until the room goes or is joined
  /// again, that this player's screen in [room] still shows the whole screen.
  ///
  /// Whatever screen is published at the time is checked — the one granted in
  /// the seating click, or one Share again brought back. An unpublish that
  /// throws is reported, not retried: the screen is already gone from the
  /// player's side, so the next check finds nothing to drop.
  void _watchScreen(Room room) {
    final participant = room.localParticipant;
    final devices = ref.read(captureDevicesRepositoryProvider);

    // A check runs long after connect(), maybe as the page is leaving, so the
    // watch holds the sink rather than a ref it might find unmounted.
    final sink = ref.read(clientErrorSinkProvider);

    _screenWatch?.cancel();
    _screenWatch = participant == null
        ? null
        : Timer.periodic(const Duration(seconds: 2), (_) async {
            try {
              await dropScreenIfNotWhole(participant, devices);
            } catch (error, stack) {
              // livekit lets the publication go before its first await, so a
              // throw means the unpublish ran only partway — a stop or a
              // renegotiation that failed. Nothing is left to retry, and
              // without this nobody would learn of it.
              if (!isExpectedClientError(error)) {
                sink.report(
                  ClientErrorReport.fromError(
                    .realtime,
                    error,
                    stack,
                    source: 'livekit:drop-screen',
                  ),
                );
              }
            }
          });
  }

  /// Re-asks, inside the click that calls it, for every required source this
  /// player is not publishing live, and publishes what comes back: restored
  /// when every source is live again, refused with what is still missing.
  ///
  /// Not asked when the room is not joined, or while its first publish is
  /// still in flight: that publish brings the camera and the microphone
  /// itself, and a second ask would put each on the air twice. The click's
  /// user activation is spent all the same, so a caller must not take it for
  /// a restore that worked — the screen comes back only with another press. A
  /// room left [RecordingRoomState.isDisconnected] is the caller's to join
  /// again: nothing else would.
  ///
  /// Everything it reads is read before its first await, so the screen picker
  /// opens while the click's user activation still holds.
  Future<CaptureRestoreOutcome> restoreCapture() async {
    final room = state.room;
    final participant = room.localParticipant;

    if (_isConnecting ||
        participant == null ||
        room.connectionState != livekit.ConnectionState.connected) {
      return const .notAsked();
    }

    final refusal = await restorePlayerCapture(
      participant,
      ref.read(restoreCaptureUseCaseProvider),
      ref.read(captureDevicesRepositoryProvider),
      isScreenCapable: ref.read(isScreenCaptureSupportedProvider),
    );

    return refusal == null ? const .restored() : .refused(refusal);
  }
}

/// What bringing one of a player's sources into the room came to.
enum _SourceOutcome {
  live,

  /// The device was opened now, and the browser refused it.
  denied,

  /// A track held from the click that the room did not take.
  unpublished,
}

/// Publishes a player's media: the tracks granted in the click when [held]
/// carries them, the devices opened now otherwise (a reload, a later round).
///
/// A held camera and microphone are published as granted. A grant held for a
/// waiting seat carries only the screen — the seat stopped the other two so no
/// camera light burned while it waited — and they are opened here instead;
/// the browser usually remembers the click's answer. Each source is brought
/// on its own, so one failure does not keep the rest off the air. A refused
/// device reads as its permission; a held track the room did not take reads
/// as the stream unavailable.
///
/// Every held track is published before any device is opened, the screen
/// first. The browser may ask for the camera again — a one-time grant, one
/// that lapsed while the seat waited — and a held track waiting behind that
/// prompt is owned by nobody: the grant has let it go, the room has not taken
/// it, and the screen cannot be asked for again without a click.
///
/// Before any of it, who may subscribe is set (see [applySpectatorAccess]):
/// only the players among [remoteIdentities] — the opponent — unless
/// [isVisibleToSpectators]. Set after it, a track would reach every spectator
/// already in the room for as long as the permissions took to follow.
@visibleForTesting
Future<RecordingRoomError?> publishPlayerMedia(
  LocalParticipant participant,
  CaptureGrant? held, {
  bool isVisibleToSpectators = false,
  Iterable<String> remoteIdentities = const [],
}) async {
  applySpectatorAccess(
    participant,
    isVisible: isVisibleToSpectators,
    remoteIdentities: remoteIdentities,
  );

  final camera = held?.camera;
  final microphone = held?.microphone;
  final screen = held?.screen;

  final screenOutcome = screen == null
      ? null
      : await _publish(screen, participant.publishVideoTrack);

  final heldCameraOutcome = camera == null
      ? null
      : await _publish(camera, participant.publishVideoTrack);

  final heldMicrophoneOutcome = microphone == null
      ? null
      : await _publish(microphone, participant.publishAudioTrack);

  final cameraOutcome =
      heldCameraOutcome ??
      await _open(() => participant.setCameraEnabled(true));

  final microphoneOutcome =
      heldMicrophoneOutcome ??
      await _open(() => participant.setMicrophoneEnabled(true));

  final outcomes = [cameraOutcome, microphoneOutcome, ?screenOutcome];

  return switch ((cameraOutcome, microphoneOutcome)) {
    (.denied, .denied) => .bothPermissions,
    (.denied, _) => .cameraPermission,
    (_, .denied) => .microphonePermission,
    _ when outcomes.contains(_SourceOutcome.unpublished) => .streamUnavailable,
    _ => null,
  };
}

/// The identity the server gives a player in a game's room
/// (`LiveKitService.createToken`): `player-<userId>`. A spectator's is
/// `spectator-<random>`, and the recorder's is neither.
const _playerIdentityPrefix = 'player-';

/// Lets everyone subscribe to [participant]'s tracks when [isVisible], and
/// otherwise only the players among [remoteIdentities] — in a game's room,
/// the opponent. A spectator is never named. The recorder needs no name: the
/// SFU exempts it (EG-639 Task 1), so the recording never depends on this.
///
/// Each name is let in to every track, so a track published later — a screen
/// Share again brings back — reaches the opponent too. A name not in the list
/// is let in to nothing, so the list is sent again whenever someone joins.
@visibleForTesting
void applySpectatorAccess(
  LocalParticipant participant, {
  required bool isVisible,
  required Iterable<String> remoteIdentities,
}) {
  participant.setTrackSubscriptionPermissions(
    allParticipantsAllowed: isVisible,
    trackPermissions: isVisible
        ? const []
        : remoteIdentities
              .where((identity) => identity.startsWith(_playerIdentityPrefix))
              .map(
                (identity) => ParticipantTrackPermission(identity, true, null),
              )
              .toList(),
  );
}

/// Whether [event] means the permissions must be sent again: someone joined,
/// or the room came back.
@visibleForTesting
bool needsSpectatorAccessAgain(RoomEvent event) =>
    event is ParticipantConnectedEvent || event is RoomReconnectedEvent;

/// Brings back what a Full game requires of [participant] and is not live:
/// asks [restore] for every source missing from the room — the screen picker
/// opening before anything here is awaited, inside the click — unmutes every
/// source that is only muted, then publishes what the browser handed back and
/// has not ended since, as [devices] tells.
///
/// Each source on its own: one refused, one that will not unmute, one the
/// browser ended before its publish and one the room does not take (the last
/// two stopped, as [publishPlayerMedia] stops a held track it could not
/// publish) are each named, and the rest still go on the air. Null when every
/// source is back.
@visibleForTesting
Future<CaptureRefusal?> restorePlayerCapture(
  LocalParticipant participant,
  RestoreCaptureUseCase restore,
  CaptureDevicesRepository devices, {
  required bool isScreenCapable,
}) async {
  final gaps = captureGapsOf(participant, isScreenCapable: isScreenCapable);

  // Asked before the first await below: the picker needs the click.
  final restoring = restore(gaps.unpublished);
  final stillMuted = <CaptureSource>{};

  // One at a time: unmuting may restart a device, and with it ask again.
  for (final source in gaps.muted) {
    if (!await _unmute(participant, source)) stillMuted.add(source);
  }

  final (:screen, :camera, :microphone, :refusal) = await restoring;

  // Each track is checked for an end just before its own publish, not when the
  // restore handed it over: the unmutes above, and every publish before it,
  // leave the browser time to end it too.
  final unpublished = {
    if (screen != null &&
        await _publishLive(screen, participant.publishVideoTrack, devices) ==
            .unpublished)
      CaptureSource.screen,
    if (camera != null &&
        await _publishLive(camera, participant.publishVideoTrack, devices) ==
            .unpublished)
      CaptureSource.camera,
    if (microphone != null &&
        await _publishLive(
              microphone,
              participant.publishAudioTrack,
              devices,
            ) ==
            .unpublished)
      CaptureSource.microphone,
  };

  final missing = {...?refusal?.missing, ...stillMuted, ...unpublished};
  final isWrongSurface = refusal?.isWrongSurface ?? false;

  return missing.isEmpty && !isWrongSurface
      ? null
      : CaptureRefusal(missing: missing, isWrongSurface: isWrongSurface);
}

/// Unmutes the publication of [source]; false when its device would not come
/// back.
Future<bool> _unmute(LocalParticipant participant, CaptureSource source) async {
  try {
    await participant
        .getTrackPublicationBySource(trackSourceOf(source))
        ?.unmute();

    return true;
  } catch (_) {
    return false;
  }
}

/// Unpublishes this player's screen when it no longer shows the whole screen,
/// so the server's poll sees it missing (spec: a switch to a tab or a window
/// is a lapse). True when it dropped one.
///
/// The switch ends nothing — the share goes on, from a tab — so neither the
/// SDK nor the server would ever see it gone. The room stops a track it
/// unpublishes (livekit's `stopLocalTrackOnUnpublish`, on by default), so the
/// tab is handed back too, and Share again asks for the whole screen anew.
@visibleForTesting
Future<bool> dropScreenIfNotWhole(
  LocalParticipant participant,
  CaptureDevicesRepository devices,
) async {
  final screen = participant.getTrackPublicationBySource(.screenShareVideo);
  final track = screen?.track;

  if (screen == null ||
      track is! LocalVideoTrack ||
      devices.isStillWholeScreen(track)) {
    return false;
  }

  await participant.removePublishedTrack(screen.sid);

  return true;
}

Future<_SourceOutcome> _open(Future<Object?> Function() open) async {
  try {
    await open();

    return .live;
  } catch (_) {
    return .denied;
  }
}

/// Publishes [track], held from the click. One the room did not take is
/// stopped: nothing else owns it any more, and its device would stay on.
Future<_SourceOutcome> _publish<T extends LocalTrack>(
  T track,
  Future<Object?> Function(T track) publish,
) async {
  try {
    await publish(track);

    return .live;
  } catch (_) {
    await _stop(track);

    return .unpublished;
  }
}

/// Publishes [track], handed back by a restore, unless [devices] says the
/// browser has ended it since — the player stopping the share from the
/// browser's own bar while the camera was asked for, say. That track's one
/// `ended` has fired, and LiveKit listens for it only once the track is
/// published: on the air it would read as live for the rest of the game, and
/// neither Share again nor the server would see it gone. An ended track is
/// stopped and reads as unpublished.
///
/// Nothing is awaited between the check and the start of the publish.
Future<_SourceOutcome> _publishLive<T extends LocalTrack>(
  T track,
  Future<Object?> Function(T track) publish,
  CaptureDevicesRepository devices,
) async {
  if (!devices.hasEnded(track)) return _publish(track, publish);

  await _stop(track);

  return .unpublished;
}

/// Hands [track]'s device back to the browser.
Future<void> _stop(LocalTrack track) async {
  try {
    await track.stop();
  } catch (_) {
    // Stopping is cleanup only; the failure that matters is reported.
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
