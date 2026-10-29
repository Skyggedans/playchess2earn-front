import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/data/datasources/screen_capture.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/features/recording/data/datasources/screen_capture_web.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/capture_devices_repository.dart';

/// The browser's capture devices, through livekit's track factories.
///
/// Any throw is a refusal: a dismissed picker, a denied prompt, a missing
/// device and a mobile browser all end the same way for the player — that
/// source was not handed over.
class CaptureDevicesRepositoryImpl implements CaptureDevicesRepository {
  const CaptureDevicesRepositoryImpl();

  @override
  bool get isScreenCaptureSupported => browserCanShareScreen();

  @override
  Future<ScreenCapture> captureScreen() async {
    final LocalVideoTrack track;

    try {
      track = await LocalVideoTrack.createScreenShareTrack(
        const _WholeScreenOptions(),
      );
    } catch (_) {
      return (isGranted: false, isWholeScreen: false, track: null);
    }

    return (isGranted: true, isWholeScreen: isWholeScreen(track), track: track);
  }

  @override
  Future<CameraCapture> openCamera() async {
    try {
      return (
        isGranted: true,
        track: await LocalVideoTrack.createCameraTrack(),
      );
    } catch (_) {
      return (isGranted: false, track: null);
    }
  }

  @override
  Future<MicrophoneCapture> openMicrophone() async {
    try {
      return (isGranted: true, track: await LocalAudioTrack.create());
    } catch (_) {
      return (isGranted: false, track: null);
    }
  }

  /// Read off the track's settings on every call, as the grant reads them:
  /// the surface changes under a live share.
  @override
  bool isStillWholeScreen(LocalVideoTrack track) => isWholeScreen(track);

  @override
  void Function() whenEnded(LocalTrack track, void Function() onEnded) =>
      whenTrackEnded(track, onEnded);

  @override
  bool hasEnded(LocalTrack track) => hasTrackEnded(track);
}

/// The picker opened on the entire screen, this tab left out of it.
///
/// livekit's options have no `displaySurface`, and the video constraints are
/// whatever `toMediaConstraintsMap()` returns, so the hint is added there. It
/// is a preference, not a guarantee — the player can still pick a tab or a
/// window, which is why the track is checked after the grant.
class _WholeScreenOptions extends ScreenShareCaptureOptions {
  const _WholeScreenOptions() : super(selfBrowserSurface: 'exclude');

  @override
  Map<String, dynamic> toMediaConstraintsMap() => {
    ...super.toMediaConstraintsMap(),
    'displaySurface': 'monitor',
  };
}
