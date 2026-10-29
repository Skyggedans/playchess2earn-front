import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart';

/// One of the player's own publications in the room, minus LiveKit: its
/// source, the track behind it when the test gives one, and whether it is
/// muted.
///
/// Generic over its track as livekit's is, so a publish can hand one back as
/// the `LocalTrackPublication<LocalVideoTrack>` it promises; written without a
/// type argument it is any local track's.
class FakeLocalPublication<T extends LocalTrack> extends Fake
    implements LocalTrackPublication<T> {
  FakeLocalPublication(
    this.source, {
    this.track,
    this._isMuted = false,
    this._isUnmuteFailing = false,
    this._unmuteGate,
  });

  @override
  final TrackSource source;

  @override
  final T? track;

  /// How often [unmute] was called, the ones that threw included.
  int unmuteCount = 0;

  bool _isMuted;

  /// The device behind it will not come back, every time it is tried: with
  /// livekit's default `stopOnMute`, an unmute restarts the track, and the
  /// browser refuses a revoked permission or an unplugged device.
  final bool _isUnmuteFailing;

  /// Holds [unmute]'s answer until the test completes it, the way a device
  /// restarted by an unmute may ask the browser again and wait on the player.
  final Completer<void>? _unmuteGate;

  /// The participant whose log an unmute lands in, once one holds this.
  FakeLocalParticipant? _owner;

  @override
  String get sid => 'pub-${source.name}';

  @override
  bool get muted => _isMuted;

  /// Unmutes it, or throws and leaves it muted when [_isUnmuteFailing]; a
  /// failed unmute is not in the owner's log.
  @override
  Future<void> unmute({bool stopOnMute = true}) async {
    unmuteCount++;

    await _unmuteGate?.future;

    if (_isUnmuteFailing) throw Exception('device gone');

    _isMuted = false;
    _owner?.calls.add('unmute:${source.name}');
  }
}

/// The player's side of the room, minus LiveKit: the publications it holds,
/// and one log, in order, of what the code under test asked of it.
///
/// Only what that code calls is here; anything else is a miswiring and
/// throws, as a [Fake] does.
class FakeLocalParticipant extends Fake implements LocalParticipant {
  FakeLocalParticipant({
    List<FakeLocalPublication> publications = const [],
    this._cameraGate,
  }) : _publications = [...publications] {
    for (final publication in _publications) {
      publication._owner = this;
    }
  }

  final List<FakeLocalPublication> _publications;

  /// Holds [setCameraEnabled]'s answer until the test completes it, the way
  /// the browser's camera prompt stays open for as long as the player takes.
  final Completer<void>? _cameraGate;

  /// What was asked, in order: `publishVideoTrack:<source>`,
  /// `publishAudioTrack`, `unmute:<source>`, `removePublishedTrack:<sid>`,
  /// `setTrackSubscriptionPermissions`, `setCameraEnabled:<enabled>` and
  /// `setMicrophoneEnabled:<enabled>`. A publish the SFU refused published
  /// nothing and is not in it.
  final List<String> calls = [];

  /// What the last [setTrackSubscriptionPermissions] named.
  List<ParticipantTrackPermission>? lastPermissions;

  /// What the last [setTrackSubscriptionPermissions] allowed everyone.
  bool? lastAllParticipantsAllowed;

  /// The source whose publish the SFU refuses, every time it is tried.
  TrackSource? failPublishOf;

  /// What [removePublishedTrack] throws, every time, once it has let the
  /// publication go: livekit's drops it before its first await, so a stop or
  /// a renegotiation that fails after that leaves it gone all the same.
  Object? unpublishFailure;

  @override
  LocalTrackPublication? getTrackPublicationBySource(TrackSource source) =>
      _publications.firstWhereOrNull(
        (publication) => publication.source == source,
      );

  @override
  Future<LocalTrackPublication<LocalVideoTrack>> publishVideoTrack(
    LocalVideoTrack track, {
    VideoPublishOptions? publishOptions,
  }) async {
    if (track.source == failPublishOf) throw Exception('publish refused');

    calls.add('publishVideoTrack:${track.source.name}');

    return _hold(
      FakeLocalPublication<LocalVideoTrack>(track.source, track: track),
    );
  }

  @override
  Future<LocalTrackPublication<LocalAudioTrack>> publishAudioTrack(
    LocalAudioTrack track, {
    AudioPublishOptions? publishOptions,
  }) async {
    if (track.source == failPublishOf) throw Exception('publish refused');

    calls.add('publishAudioTrack');

    return _hold(
      FakeLocalPublication<LocalAudioTrack>(track.source, track: track),
    );
  }

  @override
  Future<void> removePublishedTrack(
    String trackSid, {
    bool notify = true,
  }) async {
    calls.add('removePublishedTrack:$trackSid');
    _publications.removeWhere((publication) => publication.sid == trackSid);

    final failure = unpublishFailure;

    if (failure != null) throw failure;
  }

  @override
  void setTrackSubscriptionPermissions({
    required bool allParticipantsAllowed,
    List<ParticipantTrackPermission> trackPermissions = const [],
  }) {
    calls.add('setTrackSubscriptionPermissions');
    lastAllParticipantsAllowed = allParticipantsAllowed;
    lastPermissions = trackPermissions;
  }

  /// Logged when asked; enabling puts the camera on the air once the camera
  /// gate, if any, lets it through.
  @override
  Future<LocalTrackPublication?> setCameraEnabled(
    bool enabled, {
    CameraCaptureOptions? cameraCaptureOptions,
  }) async {
    calls.add('setCameraEnabled:$enabled');

    await _cameraGate?.future;

    return enabled ? _enable(.camera) : null;
  }

  /// Logged when asked; enabling puts the microphone on the air.
  @override
  Future<LocalTrackPublication?> setMicrophoneEnabled(
    bool enabled, {
    AudioCaptureOptions? audioCaptureOptions,
  }) async {
    calls.add('setMicrophoneEnabled:$enabled');

    return enabled ? _enable(.microphone) : null;
  }

  /// The live publication of [source], held from now on as livekit's own
  /// enable publishes one when none is there.
  LocalTrackPublication _enable(TrackSource source) =>
      getTrackPublicationBySource(source) ??
      _hold(FakeLocalPublication(source));

  /// Keeps [publication] as the room would, so its source reads as published
  /// from now on.
  FakeLocalPublication<T> _hold<T extends LocalTrack>(
    FakeLocalPublication<T> publication,
  ) {
    publication._owner = this;
    _publications.add(publication);

    return publication;
  }
}
