import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

/// Regression guard for the lobby REST / realtime split (EG-122).
///
/// Before the split, `lobbyRepositoryProvider` both owned the REST CancelToken
/// and watched the STOMP channel, so a websocket re-settle (triggered by a
/// session-token refresh) tore the repository down mid-flight and cancelled the
/// in-flight `GET /lobby`. These tests pin the decoupled lifetimes: the REST
/// path must survive a reconnect, the realtime path must rebuild to re-subscribe.
void main() {
  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        // A bare Dio — no request is issued; the providers are only read.
        authorizedDioProvider.overrideWith((ref) => Dio()),
        // A never-activated STOMP client stands in for the real transport: with
        // startConnected: false no socket opens and no channel ever subscribes.
        // Each build returns a fresh client, mirroring the real provider, so an
        // invalidate propagates a new value to its watchers.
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

  group('lobby REST / realtime provider decoupling', () {
    test(
      'a websocket re-settle rebuilds the realtime repo but not the REST path',
      () {
        final container = makeContainer();

        // Keep the graph alive so autoDispose does not confound identity checks.
        container.listen(lobbyRemoteDataSourceProvider, (_, _) {});
        container.listen(lobbyRepositoryProvider, (_, _) {});
        container.listen(lobbyUpdatesRepositoryProvider, (_, _) {});

        final remoteBefore = container.read(lobbyRemoteDataSourceProvider);
        final repoBefore = container.read(lobbyRepositoryProvider);
        final updatesBefore = container.read(lobbyUpdatesRepositoryProvider);

        // A session-token refresh rebuilds the STOMP client; reproduce that.
        container.invalidate(authorizedChanneledStompClientProvider);

        final remoteAfter = container.read(lobbyRemoteDataSourceProvider);
        final repoAfter = container.read(lobbyRepositoryProvider);
        final updatesAfter = container.read(lobbyUpdatesRepositoryProvider);

        expect(
          identical(remoteBefore, remoteAfter),
          isTrue,
          reason:
              'the REST data source owns the CancelToken; a reconnect must not '
              'recreate it — that recreation is what cancelled the in-flight GET',
        );
        expect(
          identical(repoBefore, repoAfter),
          isTrue,
          reason: 'the REST repository must survive a reconnect',
        );
        expect(
          identical(updatesBefore, updatesAfter),
          isFalse,
          reason:
              'the realtime repository must rebuild so it re-subscribes to the '
              'fresh channel',
        );
      },
    );

    test('the REST data source is torn down once its consumers go away', () async {
      final container = makeContainer();

      final subscription = container.listen(
        lobbyRemoteDataSourceProvider,
        (_, _) {},
      );

      final before = subscription.read();

      // Leaving the lobby removes the last listener.
      subscription.close();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final after = container.read(lobbyRemoteDataSourceProvider);

      expect(
        identical(before, after),
        isFalse,
        reason:
            'autoDispose tears the source down when the lobby is left, so its '
            'onDispose cancels the pending read — cancel-on-leave is preserved',
      );
    });
  });
}
