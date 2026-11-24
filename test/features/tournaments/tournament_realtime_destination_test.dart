import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';

/// The providers must subscribe to the interpolated topics, not to literals.
///
/// `tournament_topics_test.dart` pins the strings; this pins the wiring, which
/// is where the bug actually lived — the helper is only useful if the providers
/// call it.
void main() {
  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        // A never-activated client: no socket opens and no channel subscribes,
        // but each channel still records the destination it was built for.
        // Signed in, so the public topics ride the authorized client too.
        sessionAccessTokenProvider.overrideWithValue('a.real.token'),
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

    return container;
  }

  group('tournament realtime destinations', () {
    test('the arena scoreboard subscribes to the interpolated topic', () {
      final container = makeContainer();

      final dataSource = container.read(tournamentRealtimeProvider('t-9'));

      expect(dataSource.destination, '/topic/tournament/t-9');
    });

    test("the player's own channel subscribes to the interpolated topic", () {
      final container = makeContainer();

      final dataSource = container.read(tournamentUserRealtimeProvider(42));

      expect(dataSource.destination, '/topic/user/42/tournament');
    });
  });
}
