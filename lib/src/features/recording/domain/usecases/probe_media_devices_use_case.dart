import 'package:livekit_client/livekit_client.dart';

/// One device's answer: whether it opened, and the live track if it did.
///
/// The verdict is carried separately from the track rather than inferred from
/// `track != null`, so "it opened" stays a fact the caller states rather than
/// one a null stands in for.
typedef CameraProbe = ({bool isGranted, LocalVideoTrack? track});
typedef MicrophoneProbe = ({bool isGranted, LocalAudioTrack? track});

/// Opens the camera and the microphone, without a room.
///
/// Acquiring a track *is* the permission request on every platform this ships
/// to — there is no separate permission API worth adding for the web, which is
/// the primary target. Each device is opened independently so one refusal does
/// not hide the other's answer.
///
/// The tracks come back live and owned by the caller, which is what lets the
/// waiting room show a self-preview from the same acquisition rather than
/// opening the camera twice.
class ProbeMediaDevicesUseCase {
  const ProbeMediaDevicesUseCase();

  Future<CameraProbe> camera() async {
    try {
      return (
        isGranted: true,
        track: await LocalVideoTrack.createCameraTrack(),
      );
    } catch (_) {
      return (isGranted: false, track: null);
    }
  }

  Future<MicrophoneProbe> microphone() async {
    try {
      return (isGranted: true, track: await LocalAudioTrack.create());
    } catch (_) {
      return (isGranted: false, track: null);
    }
  }
}
