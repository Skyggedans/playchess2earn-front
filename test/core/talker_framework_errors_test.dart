import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';

/// Talker owns `FlutterError.onError` while it lives, and a test that builds
/// the app's providers builds it. Taking that handler without passing the
/// error on to the one it replaced means the test binding never hears a
/// framework error: an overflow, a failed assertion or a build exception is
/// logged by Talker and the test passes regardless — EG-619's rail overflowed
/// by 166px in eleven tests and not one of them failed (EG-623).
void main() {
  test('the talker passes a framework error on to the handler it replaced', () {
    final seen = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;

    FlutterError.onError = seen.add;
    addTearDown(() => FlutterError.onError = previous);

    final container = ProviderContainer();

    addTearDown(container.dispose);

    container.read(talkerProvider);

    final details = FlutterErrorDetails(exception: Exception('overflow'));

    FlutterError.onError!(details);

    expect(seen, [details]);
  });

  test('and gives the handler back when it is disposed', () {
    final previous = FlutterError.onError;
    final container = ProviderContainer();

    container.read(talkerProvider);
    container.dispose();

    expect(FlutterError.onError, previous);
  });
}
