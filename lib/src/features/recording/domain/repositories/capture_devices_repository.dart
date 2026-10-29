import 'package:livekit_client/livekit_client.dart';

/// The screen's answer: whether one was handed over, whether it is the entire
/// screen rather than a tab or a window, and the live track if there is one.
///
/// Each verdict is carried beside the track rather than read off a null, so
/// "it opened" stays a fact the repository states.
typedef ScreenCapture = ({
  bool isGranted,
  bool isWholeScreen,
  LocalVideoTrack? track,
});

typedef CameraCapture = ({bool isGranted, LocalVideoTrack? track});

typedef MicrophoneCapture = ({bool isGranted, LocalAudioTrack? track});

/// The browser's capture devices.
///
/// Opening a track *is* the permission request on every platform this ships
/// to. Every track comes back live and owned by the caller.
abstract interface class CaptureDevicesRepository {
  /// Whether this browser can capture a whole screen and say that it did.
  bool get isScreenCaptureSupported;

  /// Opens the screen picker. Reaches the browser before its first await,
  /// because the picker needs the click's user activation.
  Future<ScreenCapture> captureScreen();

  Future<CameraCapture> openCamera();

  Future<MicrophoneCapture> openMicrophone();

  /// Whether [track] still captures an entire screen. Chrome's "Share this tab
  /// instead" moves a live share to a tab without ending it.
  bool isStillWholeScreen(LocalVideoTrack track);

  /// Calls [onEnded] when the browser ends [track]; returns the call that
  /// stops listening. A track the browser ended before this was called is
  /// never reported here — ask [hasEnded].
  void Function() whenEnded(LocalTrack track, void Function() onEnded);

  /// Whether the browser has already ended [track], heard or not: its one
  /// `ended` may have fired while nothing listened, during a later prompt.
  bool hasEnded(LocalTrack track);
}
