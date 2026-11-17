import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// The search page's controller over the real repositories, as the app wires
/// them, rather than over values that live for ever.
///
/// The REST repository owns the token its read is cancelled by, and the push
/// half owns the player's STOMP subscription: both are autoDispose, so each
/// lives only as long as something listens to it.
void main() {
  test(
    "the search page's first answer comes back from a real repository over a slow server, whose read is not cancelled under it",
    () async {
      final container = _container();

      // Watched, as the page does.
      container.listen(matchmakingControllerProvider, (_, _) {});

      // A cancelled read is retried by the provider and cancelled again, so the
      // failure shows as a spinner that never ends, not as an error (EG-764).
      final state = await container
          .read(matchmakingControllerProvider.future)
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () => fail(
              'no matchmaking state in 3 s: the repository was disposed under '
              'GET /matchmaking, which Dio ended with "request cancelled"',
            ),
          );

      expect(state.phase, MatchmakingPhase.searching);
    },
  );

  test(
    "the player's matchmaking channel stays subscribed for as long as the search page watches it",
    () async {
      final container = _container();

      container.listen(matchmakingControllerProvider, (_, _) {});

      await container
          .read(matchmakingControllerProvider.future)
          .timeout(const Duration(seconds: 3));

      // Past the frame an unlistened autoDispose provider is torn down in.
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // The offer the other player's arrival makes is pushed here and nowhere
      // else: a channel closed behind the page leaves the searcher on the
      // spinner while the server waits for their confirmation.
      expect(
        container.exists(
          authorizedStompChannelProvider('/topic/user/1/matchmaking'),
        ),
        isTrue,
      );
    },
  );
}

ProviderContainer _container() {
  final dio = Dio(BaseOptions(baseUrl: 'http://e2e.invalid'))
    ..httpClientAdapter = _SlowServer();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _user),
      authorizedDioProvider.overrideWithValue(dio),
      // A never-activated client: no socket opens, and a channel is only ever
      // created and dropped.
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

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);

/// Answers GET /matchmaking with a search already running after a pause, the
/// way a network does, and honours a cancelled token the way Dio's own
/// adapters do.
class _SlowServer implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await Future.any([
      Future<void>.delayed(const Duration(milliseconds: 50)),
      ?cancelFuture,
    ]);

    if (options.cancelToken?.isCancelled ?? false) {
      throw DioException.requestCancelled(
        requestOptions: options,
        reason: options.cancelToken!.cancelError?.message,
      );
    }

    return ResponseBody.fromString(
      jsonEncode({
        'phase': 'SEARCHING',
        'criteria': {
          'bet': 0,
          'variant': 'CLASSIC',
          'timeLimit': 'LIMITED',
          'side': 'RANDOM',
          'time': 300,
          'timeIncrement': 3,
          'recordable': false,
        },
        'pool': {'searching': 1},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
