// The fake tracks are real livekit tracks, built through their `@internal`
// constructors: the notifier, the room and the widgets under test take
// `LocalVideoTrack`/`LocalAudioTrack`, and only the webrtc objects underneath
// are faked.
// ignore_for_file: invalid_use_of_internal_member

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/capture_devices_repository.dart';

/// What the player picks in the browser's screen picker.
enum FakeScreenAnswer { wholeScreen, tabOrWindow, refused }

/// Capture devices whose answers are declared rather than asked of a browser.
///
/// Every answer is persistent: a device refused once stays refused for the
/// whole test, the way a browser's site permission does.
class FakeCaptureDevices implements CaptureDevicesRepository {
  FakeCaptureDevices({
    this.isScreenCaptureSupported = true,
    this._screen = .wholeScreen,
    this._isCameraGranted = true,
    this._isMicrophoneGranted = true,
    this._screenGate,
    this._isScreenEndedInPrompts = false,
  });

  @override
  final bool isScreenCaptureSupported;

  final FakeScreenAnswer _screen;
  final bool _isCameraGranted;
  final bool _isMicrophoneGranted;

  /// Holds the screen's answer until the test completes it, the way a picker
  /// stays open for as long as the player takes.
  final Completer<void>? _screenGate;

  /// The browser ends the screen while the camera is still being asked for:
  /// its `ended` fires before anything could listen for it, and never again.
  final bool _isScreenEndedInPrompts;

  /// Every source asked for, in the order asked. A source is recorded the
  /// moment it is asked, before its answer.
  final List<CaptureSource> asked = [];

  /// The last track handed out for each source, refused ones aside.
  final Map<CaptureSource, LocalTrack> opened = {};

  final Map<LocalTrack, List<void Function()>> _endedListeners = {};
  final Set<LocalTrack> _ended = {};

  /// The screens that show a tab or a window: picked as one, or switched to
  /// one since.
  final Set<LocalTrack> _notWholeScreen = {};

  /// Whether [track] was stopped — the device handed back to the browser.
  bool isStopped(LocalTrack track) {
    final mediaStreamTrack = track.mediaStreamTrack;

    return mediaStreamTrack is _FakeMediaStreamTrack &&
        mediaStreamTrack.stopCount > 0;
  }

  /// The browser ends the last screen handed out, as its own "Stop sharing"
  /// bar does: every `whenEnded` listener on it is called, once.
  void endScreen() {
    final screen = opened[CaptureSource.screen];

    if (screen == null || !_ended.add(screen)) return;

    [...?_endedListeners[screen]].forEach((onEnded) => onEnded());
  }

  /// The player moves the live [track] to a tab or a window, as Chrome's
  /// "Share this tab instead" does: the share goes on, and never ends.
  void switchToTabOrWindow(LocalVideoTrack track) => _notWholeScreen.add(track);

  @override
  bool isStillWholeScreen(LocalVideoTrack track) =>
      !_notWholeScreen.contains(track);

  @override
  bool hasEnded(LocalTrack track) => _ended.contains(track);

  @override
  Future<ScreenCapture> captureScreen() async {
    asked.add(.screen);

    await _screenGate?.future;

    if (_screen == .refused) {
      return (isGranted: false, isWholeScreen: false, track: null);
    }

    final track = fakeVideoTrack(.screenShareVideo);

    opened[CaptureSource.screen] = track;

    if (_screen == .tabOrWindow) _notWholeScreen.add(track);

    return (
      isGranted: true,
      isWholeScreen: _screen == .wholeScreen,
      track: track,
    );
  }

  @override
  Future<CameraCapture> openCamera() async {
    asked.add(.camera);

    if (_isScreenEndedInPrompts) endScreen();

    if (!_isCameraGranted) return (isGranted: false, track: null);

    final track = fakeVideoTrack(.camera);

    opened[CaptureSource.camera] = track;

    return (isGranted: true, track: track);
  }

  @override
  Future<MicrophoneCapture> openMicrophone() async {
    asked.add(.microphone);

    if (!_isMicrophoneGranted) return (isGranted: false, track: null);

    final track = fakeAudioTrack();

    opened[CaptureSource.microphone] = track;

    return (isGranted: true, track: track);
  }

  @override
  void Function() whenEnded(LocalTrack track, void Function() onEnded) {
    _endedListeners.putIfAbsent(track, () => []).add(onEnded);

    return () => _endedListeners[track]?.remove(onEnded);
  }
}

/// A live video track over fake webrtc objects, for [source].
LocalVideoTrack fakeVideoTrack(TrackSource source) {
  final track = _FakeMediaStreamTrack(kind: 'video');

  return LocalVideoTrack(
    source,
    _FakeMediaStream([track]),
    track,
    source == .screenShareVideo
        ? const ScreenShareCaptureOptions()
        : const CameraCaptureOptions(),
  );
}

/// A live microphone track over fake webrtc objects.
LocalAudioTrack fakeAudioTrack() {
  final track = _FakeMediaStreamTrack(kind: 'audio');

  return LocalAudioTrack(
    .microphone,
    _FakeMediaStream([track]),
    track,
    const AudioCaptureOptions(),
  );
}

/// The server's refusal of a second recorded table: 409 with its code.
DioException fullTableHeldError() {
  final request = RequestOptions(path: '/lobby');

  return DioException(
    requestOptions: request,
    type: .badResponse,
    response: Response<dynamic>(
      requestOptions: request,
      statusCode: 409,
      data: <String, dynamic>{
        'error': 'FULL_TABLE_HELD',
        'message': 'You already have a Full table — finish or cancel it first',
      },
    ),
  );
}

/// The server's answer to an accept of a challenge withdrawn in the meantime:
/// a plain 404, with no code of a second table.
DioException challengeWithdrawnError() {
  final request = RequestOptions(path: '/lobby');

  return DioException(
    requestOptions: request,
    type: .badResponse,
    response: Response<dynamic>(requestOptions: request, statusCode: 404),
  );
}

int _nextTrackId = 0;

class _FakeMediaStreamTrack extends rtc.MediaStreamTrack {
  _FakeMediaStreamTrack({required this._kind}) : _id = 'fake-${_nextTrackId++}';

  final String _kind;
  final String _id;

  int stopCount = 0;

  bool _isEnabled = true;

  @override
  String? get id => _id;

  @override
  String? get kind => _kind;

  @override
  String? get label => 'fake $_kind';

  @override
  bool get enabled => _isEnabled;

  @override
  set enabled(bool isEnabled) => _isEnabled = isEnabled;

  @override
  bool? get muted => false;

  @override
  Future<void> stop() async => stopCount++;

  @override
  // The interface still declares it; livekit stops tracks through stop().
  // ignore: deprecated_member_use
  Future<void> dispose() async {}
}

class _FakeMediaStream extends rtc.MediaStream {
  _FakeMediaStream(this._tracks)
    : super('fake-stream-${_nextTrackId++}', 'local');

  final List<rtc.MediaStreamTrack> _tracks;

  @override
  bool? get active => true;

  @override
  // The interface still declares it; nothing here calls it.
  // ignore: deprecated_member_use
  Future<void> getMediaTracks() async {}

  @override
  Future<void> addTrack(
    rtc.MediaStreamTrack track, {
    bool addToNative = true,
  }) async => _tracks.add(track);

  @override
  Future<void> removeTrack(
    rtc.MediaStreamTrack track, {
    bool removeFromNative = true,
  }) async => _tracks.remove(track);

  @override
  List<rtc.MediaStreamTrack> getTracks() => List.of(_tracks);

  @override
  List<rtc.MediaStreamTrack> getAudioTracks() =>
      _tracks.where((track) => track.kind == 'audio').toList();

  @override
  List<rtc.MediaStreamTrack> getVideoTracks() =>
      _tracks.where((track) => track.kind == 'video').toList();
}
