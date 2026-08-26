import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/recording/application/media_readiness.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/media_readiness.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/probe_media_devices_use_case.dart';

const _gameId = 'g1';

/// Devices whose answers are declared rather than acquired — the real use case
/// opens hardware. The track stays null throughout: what the notifier maps on
/// is the verdict, and no test here needs a live feed.
class _StubProbe implements ProbeMediaDevicesUseCase {
  _StubProbe({this.isCameraGranted = true, this.isMicrophoneGranted = true});

  final bool isCameraGranted;
  final bool isMicrophoneGranted;

  int cameraCalls = 0;

  @override
  Future<CameraProbe> camera() async {
    cameraCalls++;

    return (isGranted: isCameraGranted, track: null);
  }

  @override
  Future<MicrophoneProbe> microphone() async =>
      (isGranted: isMicrophoneGranted, track: null);
}

void main() {
  ProviderContainer container(ProbeMediaDevicesUseCase probe) {
    final result = ProviderContainer(
      overrides: [probeMediaDevicesUseCaseProvider.overrideWithValue(probe)],
    );

    addTearDown(result.dispose);

    return result;
  }

  test('starts out having asked nothing', () {
    final ref = container(_StubProbe());

    expect(
      ref.read(mediaReadinessProvider(_gameId)),
      const MediaReadiness(camera: .unknown, microphone: .unknown),
    );
  });

  test('devices that open settle as granted', () async {
    final ref = container(_StubProbe());

    await ref.read(mediaReadinessProvider(_gameId).notifier).probe();

    final readiness = ref.read(mediaReadinessProvider(_gameId));

    expect(readiness.camera, MediaPermission.granted);
    expect(readiness.microphone, MediaPermission.granted);
    expect(readiness.isReady, isTrue);
    expect(readiness.isDenied, isFalse);
  });

  test('a refused camera and mic settle as denied, not as unknown', () async {
    final ref = container(
      _StubProbe(isCameraGranted: false, isMicrophoneGranted: false),
    );

    await ref.read(mediaReadinessProvider(_gameId).notifier).probe();

    final readiness = ref.read(mediaReadinessProvider(_gameId));

    expect(readiness.camera, MediaPermission.denied);
    expect(readiness.microphone, MediaPermission.denied);
    expect(readiness.isDenied, isTrue);
    expect(readiness.isReady, isFalse);
    expect(readiness.isSettled, isTrue);
  });

  // The checklist shows one line, but the devices fail separately: a refused
  // camera must not swallow the microphone's answer.
  test('one refusal does not hide the other device answer', () async {
    final ref = container(_StubProbe(isCameraGranted: false));

    await ref.read(mediaReadinessProvider(_gameId).notifier).probe();

    final readiness = ref.read(mediaReadinessProvider(_gameId));

    expect(readiness.camera, MediaPermission.denied);
    expect(readiness.microphone, MediaPermission.granted);
    expect(readiness.isDenied, isTrue);
  });

  test('probing twice opens the devices once', () async {
    final probe = _StubProbe();
    final ref = container(probe);
    final notifier = ref.read(mediaReadinessProvider(_gameId).notifier);

    await notifier.probe();
    await notifier.probe();

    expect(probe.cameraCalls, 1);
  });

  test('retry asks the devices again', () async {
    final probe = _StubProbe();
    final ref = container(probe);
    final notifier = ref.read(mediaReadinessProvider(_gameId).notifier);

    await notifier.probe();
    await notifier.retry();

    expect(probe.cameraCalls, 2);
  });

  group('MediaReadiness', () {
    test('is ready only when both devices answered yes', () {
      expect(
        const MediaReadiness(camera: .granted, microphone: .granted).isReady,
        isTrue,
      );
      expect(
        const MediaReadiness(camera: .granted, microphone: .denied).isReady,
        isFalse,
      );
    });

    test('a half-refusal still counts as denied', () {
      const readiness = MediaReadiness(camera: .granted, microphone: .denied);

      expect(readiness.isDenied, isTrue);
      expect(readiness.isSettled, isTrue);
    });

    test('is unsettled while a prompt is up', () {
      const readiness = MediaReadiness(
        camera: .checking,
        microphone: .checking,
      );

      expect(readiness.isSettled, isFalse);
      expect(readiness.isDenied, isFalse);
    });
  });
}
