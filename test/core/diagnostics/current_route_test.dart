import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/current_route.dart';

void main() {
  test('starts unknown', () {
    final container = ProviderContainer();

    addTearDown(container.dispose);

    expect(container.read(currentRouteProvider), isNull);
  });

  test('remembers the last pattern set', () {
    final container = ProviderContainer();

    addTearDown(container.dispose);
    container.read(currentRouteProvider.notifier).set('/game/:id');

    expect(container.read(currentRouteProvider), '/game/:id');

    container.read(currentRouteProvider.notifier).set('/lobby');

    expect(container.read(currentRouteProvider), '/lobby');
  });
}
