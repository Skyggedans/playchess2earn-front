import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';

/// The provider must subscribe to the interpolated topic, not to a literal:
/// `mission_topics_test.dart` pins the string, this pins the wiring.
void main() {
  test("the player's own missions channel subscribes to their topic", () {
    final container = ProviderContainer(
      overrides: [
        authorizedChanneledStompClientProvider.overrideWith((ref) {
          final client = ChanneledStompClient(
            'ws://localhost/test',
            startConnected: false,
          );

          ref.onDispose(client.dispose);

          return client;
        }),
      ],
    );

    addTearDown(container.dispose);

    final dataSource = container.read(missionRealtimeProvider(42));

    expect(dataSource.destination, '/topic/user/42/missions');
  });
}
