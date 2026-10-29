import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/request_capture_grant_use_case.dart';

import '../../support/fake_capture.dart';

CaptureGrant _granted(CaptureGrantOutcome outcome) => switch (outcome) {
  CaptureGranted(:final grant) => grant,
  CaptureRefused(:final refusal) => fail('expected a grant, got $refusal'),
};

CaptureRefusal _refused(CaptureGrantOutcome outcome) => switch (outcome) {
  CaptureRefused(:final refusal) => refusal,
  CaptureGranted(:final grant) => fail('expected a refusal, got $grant'),
};

void main() {
  RequestCaptureGrantUseCase useCase(FakeCaptureDevices devices) =>
      RequestCaptureGrantUseCase(repository: devices);

  test('a whole screen, a camera and a microphone make a grant', () async {
    final devices = FakeCaptureDevices();

    final grant = _granted(await useCase(devices)(isScreenCapable: true));

    expect(grant.screen, isNotNull);
    expect(grant.screen, same(devices.opened[CaptureSource.screen]));
    expect(grant.camera, same(devices.opened[CaptureSource.camera]));
    expect(grant.microphone, same(devices.opened[CaptureSource.microphone]));
    expect(grant.isScreenCapable, isTrue);
    expect(grant.isScreenLost, isFalse);
    expect(grant.seat, const CaptureSeat.pending());
    expect(devices.opened.values.where(devices.isStopped), isEmpty);
  });

  test('the screen is asked before the camera and the microphone', () async {
    final devices = FakeCaptureDevices();

    await useCase(devices)(isScreenCapable: true);

    expect(devices.asked, [
      CaptureSource.screen,
      CaptureSource.camera,
      CaptureSource.microphone,
    ]);
  });

  test('the screen is asked in the call, before anything is awaited', () async {
    final screenGate = Completer<void>();
    final devices = FakeCaptureDevices(screenGate: screenGate);

    final outcome = useCase(devices)(isScreenCapable: true);

    expect(devices.asked, [CaptureSource.screen]);

    screenGate.complete();

    _granted(await outcome);

    expect(devices.asked, [
      CaptureSource.screen,
      CaptureSource.camera,
      CaptureSource.microphone,
    ]);
  });

  test(
    'a device that cannot share a screen is granted on camera and microphone',
    () async {
      final devices = FakeCaptureDevices(isScreenCaptureSupported: false);

      final grant = _granted(await useCase(devices)(isScreenCapable: false));

      expect(devices.asked, [CaptureSource.camera, CaptureSource.microphone]);
      expect(grant.screen, isNull);
      expect(grant.isScreenCapable, isFalse);
    },
  );

  test('a tab or a window is refused as not the whole screen', () async {
    final devices = FakeCaptureDevices(screen: .tabOrWindow);

    final refusal = _refused(await useCase(devices)(isScreenCapable: true));

    expect(
      refusal,
      const CaptureRefusal(isWrongSurface: true, missing: {.screen}),
    );
    expect(devices.isStopped(devices.opened[CaptureSource.screen]!), isTrue);
    expect(devices.isStopped(devices.opened[CaptureSource.camera]!), isTrue);
    expect(
      devices.isStopped(devices.opened[CaptureSource.microphone]!),
      isTrue,
    );
  });

  test('a refused camera hands back what was already opened', () async {
    final devices = FakeCaptureDevices(isCameraGranted: false);

    final refusal = _refused(await useCase(devices)(isScreenCapable: true));

    expect(refusal.missing, {CaptureSource.camera});
    expect(refusal.isWrongSurface, isFalse);
    expect(refusal.isTableHeld, isFalse);
    expect(devices.opened.containsKey(CaptureSource.camera), isFalse);
    expect(devices.isStopped(devices.opened[CaptureSource.screen]!), isTrue);
    expect(
      devices.isStopped(devices.opened[CaptureSource.microphone]!),
      isTrue,
    );
  });

  test('every missing source is named', () async {
    final devices = FakeCaptureDevices(
      screen: .refused,
      isMicrophoneGranted: false,
    );

    final refusal = _refused(await useCase(devices)(isScreenCapable: true));

    expect(refusal.missing, {CaptureSource.screen, CaptureSource.microphone});
    expect(refusal.isWrongSurface, isFalse);
    expect(devices.isStopped(devices.opened[CaptureSource.camera]!), isTrue);
  });
}
