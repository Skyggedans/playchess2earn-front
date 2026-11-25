import 'package:flutter_test/flutter_test.dart';

import '../../tool/config_targets.dart';

/// The `test` target bakes the test-money site's API into the web build
/// (EG-852): test.playinchess.com must call test-api.playinchess.com and
/// nothing on the real API, while staying the `prod` flavor, so the tracked
/// lib/app_config.dart and every `Flavor` branch read as on the real site.
void main() {
  final prod = configTargets['prod']!;
  final testSite = configTargets['test']!;

  test('the test target calls the test API', () {
    expect(testSite.defines['baseUrl'], 'https://test-api.playinchess.com');
    expect(
      testSite.defines['webSocketUrl'],
      'https://test-api.playinchess.com/ws',
    );
    expect(
      testSite.defines['googleAuthUrl'],
      'https://test-api.playinchess.com/oauth2/authorization/google',
    );
    expect(
      testSite.defines['callbackUrlScheme'],
      'https://test.playinchess.com/auth',
    );
  });

  test('the test target defines exactly what prod defines', () {
    expect(testSite.defines.keys.toSet(), prod.defines.keys.toSet());
  });

  test('the test target is the prod flavor', () {
    expect(testSite.flavor, 'prod');
    expect(prod.flavor, 'prod');
    expect(configTargets['dev']!.flavor, 'dev');
  });

  test('no test define points at the real API or the real site', () {
    final real = testSite.defines.values.where(
      (value) =>
          value.contains('//api.playinchess.com') ||
          value.startsWith('https://playinchess.com'),
    );

    expect(real, isEmpty);
  });
}
