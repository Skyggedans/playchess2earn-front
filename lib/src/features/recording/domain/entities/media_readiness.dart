import 'package:freezed_annotation/freezed_annotation.dart';

part 'media_readiness.freezed.dart';

/// What this browser has said about one capture device.
enum MediaPermission {
  /// Not asked yet.
  unknown,

  /// The prompt is up, or the device is being opened.
  checking,

  /// A live track came back.
  granted,

  /// Refused, or no such device. On the web a refusal is sticky: the prompt
  /// will not come back, so the way out is the browser's own site settings.
  denied,
}

/// Whether the camera and microphone will actually work, asked before the game
/// starts.
///
/// The platform requires a staked game to be marked recordable, but nothing
/// verifies that a camera exists behind the flag — a dead one surfaces as a
/// finished recording with no video in it. The waiting room is the last moment
/// at which that is still cheap to find out: the table can still be cancelled.
@Freezed(fromJson: false, toJson: false)
abstract class MediaReadiness with _$MediaReadiness {
  const factory MediaReadiness({
    @Default(MediaPermission.unknown) MediaPermission camera,
    @Default(MediaPermission.unknown) MediaPermission microphone,
  }) = _MediaReadiness;

  const MediaReadiness._();

  /// Both devices answered, whichever way.
  bool get isSettled =>
      camera != .unknown &&
      camera != .checking &&
      microphone != .unknown &&
      microphone != .checking;

  /// Ready to be recorded: both devices handed over a live track.
  bool get isReady => camera == .granted && microphone == .granted;

  /// Something was refused — the state worth telling the player about.
  bool get isDenied => camera == .denied || microphone == .denied;
}
