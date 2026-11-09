import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';

/// Every request has a deadline (EG-711). Without one, a request to a server
/// that accepted the connection and never answered -- a replica being
/// recreated, a proxy holding the socket -- left its screen spinning for good.
void main() {
  test('the app client gives up on a silent server', () {
    final container = ProviderContainer();

    addTearDown(container.dispose);

    final options = container.read(dioProvider).options;

    expect(options.connectTimeout, const Duration(seconds: 15));
    expect(options.receiveTimeout, const Duration(seconds: 30));
    expect(options.sendTimeout, const Duration(seconds: 60));
  });
}
