import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/capture_devices_repository.dart';

/// What asking again for a lapsed capture came to: each track the browser
/// handed back, owned by the caller, and why the rest did not come.
///
/// A track handed back may have ended already: the browser can end the screen
/// while the camera or the microphone is still being asked for, and that one
/// `ended` has then fired with nothing listening. The caller asks
/// [CaptureDevicesRepository.hasEnded] just before it publishes each one.
///
/// [refusal] is null when every source asked for came back.
typedef CaptureRestore = ({
  LocalVideoTrack? screen,
  LocalVideoTrack? camera,
  LocalAudioTrack? microphone,
  CaptureRefusal? refusal,
});

/// Asks the browser again, in the click of Share again, for the sources a
/// player in a Full game is no longer publishing.
///
/// The order is `RequestCaptureGrantUseCase`'s: the screen before anything is
/// awaited, then the camera, then the microphone. Unlike a seating grant,
/// a refusal stops only the track it concerns: the player is already seated,
/// and every source that comes back is one gap fewer in the recording.
class RestoreCaptureUseCase {
  const RestoreCaptureUseCase({required this._repository});

  final CaptureDevicesRepository _repository;

  /// Opens each source in [missing] again: the screen first, before any await,
  /// and only the whole screen (a tab or a window is stopped and refused as
  /// isWrongSurface); then the camera, then the microphone. Keeps whatever it
  /// got even when another source is refused — each one back is one gap fewer.
  Future<CaptureRestore> call(Set<CaptureSource> missing) async {
    final screen = missing.contains(CaptureSource.screen)
        ? await _repository.captureScreen()
        : null;

    final isWrongSurface =
        screen != null && screen.isGranted && !screen.isWholeScreen;

    if (isWrongSurface) await screen.track?.stop();

    final camera = missing.contains(CaptureSource.camera)
        ? await _repository.openCamera()
        : null;

    final microphone = missing.contains(CaptureSource.microphone)
        ? await _repository.openMicrophone()
        : null;

    final screenTrack = screen != null && screen.isGranted && !isWrongSurface
        ? screen.track
        : null;

    final cameraTrack = camera != null && camera.isGranted
        ? camera.track
        : null;

    final microphoneTrack = microphone != null && microphone.isGranted
        ? microphone.track
        : null;

    final restored = <CaptureSource, LocalTrack?>{
      .camera: cameraTrack,
      .screen: screenTrack,
      .microphone: microphoneTrack,
    };

    final refused = missing.where((source) => restored[source] == null).toSet();

    return (
      screen: screenTrack,
      camera: cameraTrack,
      microphone: microphoneTrack,
      refusal: refused.isEmpty
          ? null
          : CaptureRefusal(missing: refused, isWrongSurface: isWrongSurface),
    );
  }
}
