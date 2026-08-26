import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/media_readiness.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'media_readiness.g.dart';

/// Asks the browser for the camera and the microphone before the game starts,
/// and holds the tracks so the answer can be shown rather than merely claimed.
///
/// Deliberately room-free. Joining the LiveKit room is refused for a table that
/// has not started — and it is the wrong question anyway: the waiting room is
/// asking whether this machine will hand over a camera, not whether a room is
/// up. Opening a track is how that is asked on every platform this ships to.
///
/// Keyed by game so the tracks are released when the page goes: the camera must
/// be free again by the time the game starts and the recording room publishes
/// it for real.
@riverpod
class MediaReadinessNotifier extends _$MediaReadinessNotifier {
  LocalVideoTrack? _cameraTrack;
  LocalAudioTrack? _microphoneTrack;
  bool _hasProbed = false;

  @override
  MediaReadiness build(String gameId) {
    ref.onDispose(release);

    return const MediaReadiness();
  }

  /// The live camera feed, once granted — the waiting room's self-preview comes
  /// from the same acquisition rather than opening the device a second time.
  LocalVideoTrack? get previewTrack => _cameraTrack;

  /// Opens both devices. Idempotent: the first caller wins, so any widget can
  /// drive it without coordinating.
  Future<void> probe() async {
    if (_hasProbed) return;

    _hasProbed = true;

    await _probe();
  }

  /// Asks again after a refusal.
  ///
  /// On the web a refused prompt does not come back, so this is not the way out
  /// of a denial — it is the way out of "the camera was unplugged", which is
  /// the case where re-opening genuinely succeeds.
  Future<void> retry() async {
    await release();

    _hasProbed = true;

    await _probe();
  }

  /// Hands the devices back. Safe to call twice.
  Future<void> release() async {
    final camera = _cameraTrack;
    final microphone = _microphoneTrack;

    _cameraTrack = null;
    _microphoneTrack = null;

    await camera?.stop();
    await microphone?.stop();
  }

  Future<void> _probe() async {
    state = const MediaReadiness(camera: .checking, microphone: .checking);

    final probe = ref.read(probeMediaDevicesUseCaseProvider);

    // Independently, so a refused camera does not hide the microphone's answer
    // — the checklist reports one line, but the two devices fail separately.
    final camera = await probe.camera();
    final microphone = await probe.microphone();

    _cameraTrack = camera.track;
    _microphoneTrack = microphone.track;

    state = MediaReadiness(
      camera: camera.isGranted ? .granted : .denied,
      microphone: microphone.isGranted ? .granted : .denied,
    );
  }
}

/// Readiness for [gameId], having made sure the devices were actually asked.
///
/// Opening a track raises a permission prompt, so it cannot happen during
/// build; and more than one surface shows this answer (the checklist and the
/// seat tag), so whoever mounts first drives it — [MediaReadinessNotifier.probe]
/// is idempotent, the same way the recording room's connect is.
MediaReadiness useMediaReadiness(WidgetRef ref, String gameId) {
  final context = useContext();
  final hasRequestedProbe = useRef(false);

  if (!hasRequestedProbe.value) {
    hasRequestedProbe.value = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        unawaited(ref.read(mediaReadinessProvider(gameId).notifier).probe());
      }
    });
  }

  return ref.watch(mediaReadinessProvider(gameId));
}
