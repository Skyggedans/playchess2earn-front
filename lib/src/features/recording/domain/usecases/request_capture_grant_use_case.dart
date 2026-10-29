import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/capture_devices_repository.dart';

/// Asks the browser for everything a Full game captures, in one click.
///
/// The screen goes first, before anything is awaited: the picker needs the
/// click's user activation, and a camera prompt answered slowly would use it
/// up. Only the entire screen counts — a tab or a window shows nothing the move
/// data does not, so it is handed straight back and named as the reason.
///
/// Then the camera and the microphone, each on its own, so one refusal does not
/// hide the other's answer and a refusal can name every missing source at once.
/// A refusal of any of them stops every track this call opened: nothing is
/// left capturing for a seat that will not be taken.
class RequestCaptureGrantUseCase {
  const RequestCaptureGrantUseCase({required this._repository});

  final CaptureDevicesRepository _repository;

  Future<CaptureGrantOutcome> call({required bool isScreenCapable}) async {
    final screen = isScreenCapable ? await _repository.captureScreen() : null;
    final isWrongSurface =
        screen != null && screen.isGranted && !screen.isWholeScreen;

    if (isWrongSurface) await screen.track?.stop();

    final camera = await _repository.openCamera();
    final microphone = await _repository.openMicrophone();

    final screenTrack = screen != null && screen.isGranted && !isWrongSurface
        ? screen.track
        : null;

    final cameraTrack = camera.isGranted ? camera.track : null;
    final microphoneTrack = microphone.isGranted ? microphone.track : null;

    final missing = {
      if (cameraTrack == null) CaptureSource.camera,
      if (screen != null && screenTrack == null) CaptureSource.screen,
      if (microphoneTrack == null) CaptureSource.microphone,
    };

    if (cameraTrack == null || microphoneTrack == null || missing.isNotEmpty) {
      await _stopAll([screen?.track, camera.track, microphone.track]);

      return .refused(
        CaptureRefusal(missing: missing, isWrongSurface: isWrongSurface),
      );
    }

    return .granted(
      CaptureGrant(
        camera: cameraTrack,
        microphone: microphoneTrack,
        screen: screenTrack,
      ),
    );
  }

  Future<void> _stopAll(List<LocalTrack?> tracks) =>
      Future.wait(tracks.nonNulls.map((track) => track.stop()));
}
