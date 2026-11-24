import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

/// A signed-out visitor follows the public lobby live (EG-826).
///
/// The authorized client never connects without a token, so a guest on it saw
/// a game posted elsewhere only after a reload. The public topics the server
/// lets anyone SUBSCRIBE to ride the anonymous socket while signed out and the
/// authorized one once signed in — one subscription at a time, never both.
class _Token extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? token) => state = token;
}

final _tokenProvider = NotifierProvider<_Token, String?>(_Token.new);

ChanneledStompClient _idleClient(Ref ref) {
  final client = ChanneledStompClient(
    'ws://localhost/test',
    startConnected: false,
  );

  ref.onDispose(client.dispose);

  return client;
}

String _frame(String id) => jsonEncode({
  'id': id,
  'b': 10,
  's': 'RANDOM',
  'v': 'CLASSIC',
  'tl': 'LIMITED',
  'ty': 'PUBLIC',
  'ca': '2026-11-24T10:00:00Z',
  't': 180,
  'ti': 0,
  'cn': 'desktop-player',
  'st': 'WAIT',
});

void _push(ChanneledStompClient client, String destination, String id) {
  client
      .getChannelFor(destination)
      .onRxData(StompFrame(command: 'MESSAGE', body: _frame(id)));
}

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        sessionAccessTokenProvider.overrideWith(
          (ref) => ref.watch(_tokenProvider),
        ),
        authorizedChanneledStompClientProvider.overrideWith(_idleClient),
        channeledStompClientProvider().overrideWith(_idleClient),
      ],
    );

    addTearDown(container.dispose);
  });

  ChanneledStompClient anonymous() =>
      container.read(channeledStompClientProvider());

  ChanneledStompClient authorized() =>
      container.read(authorizedChanneledStompClientProvider);

  Future<List<String>> collect(
    Stream<Game> Function() stream,
    void Function() push,
  ) async {
    final ids = <String>[];
    final subscription = stream().listen((game) => ids.add(game.id));

    push();
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    return ids;
  }

  group('a guest follows the lobby live', () {
    test(
      'a game pushed on /topic/lobby reaches a signed-out visitor',
      () async {
        container.listen(lobbyUpdatesProvider, (_, _) {});

        final ids = await collect(
          () => container.read(lobbyUpdatesProvider),
          () => _push(anonymous(), '/topic/lobby', 'g-guest'),
        );

        expect(ids, ['g-guest']);
      },
    );

    test(
      'a game pushed on the filtered topic reaches a signed-out visitor',
      () async {
        const topic = '/topic/lobby/filter/abc';

        container.listen(lobbyFilteredUpdatesProvider(topic), (_, _) {});

        final ids = await collect(
          () => container.read(lobbyFilteredUpdatesProvider(topic)),
          () => _push(anonymous(), topic, 'g-filtered'),
        );

        expect(ids, ['g-filtered']);
      },
    );

    test(
      'signing in moves the subscription to the authorized socket, once',
      () async {
        container.listen(lobbyUpdatesProvider, (_, _) {});

        container.read(_tokenProvider.notifier).set('a.real.token');
        await Future<void>.delayed(Duration.zero);

        final fromAuthorized = await collect(
          () => container.read(lobbyUpdatesProvider),
          () => _push(authorized(), '/topic/lobby', 'g-signed-in'),
        );

        final fromAnonymous = await collect(
          () => container.read(lobbyUpdatesProvider),
          () => _push(anonymous(), '/topic/lobby', 'g-stale'),
        );

        expect(fromAuthorized, ['g-signed-in']);
        expect(fromAnonymous, isEmpty);
      },
    );

    test('signing out moves it back to the anonymous socket', () async {
      container
        ..read(_tokenProvider.notifier).set('a.real.token')
        ..listen(lobbyUpdatesProvider, (_, _) {});

      container.read(_tokenProvider.notifier).set(null);
      await Future<void>.delayed(Duration.zero);

      final ids = await collect(
        () => container.read(lobbyUpdatesProvider),
        () => _push(anonymous(), '/topic/lobby', 'g-signed-out'),
      );

      expect(ids, ['g-signed-out']);
    });
  });

  group('a guest follows a tournament scoreboard live', () {
    test(
      'the arena topic rides the anonymous socket when signed out',
      () async {
        container.listen(tournamentRealtimeProvider('t-9'), (_, _) {});

        final dataSource = container.read(tournamentRealtimeProvider('t-9'));
        var arrivals = 0;

        // A frame that does not decode still arrives — as an error — which is
        // all this needs: proof the scoreboard listens on the guest's socket.
        final subscription = dataSource.watchStandings().listen(
          (_) => arrivals++,
          onError: (Object _) => arrivals++,
        );

        anonymous()
            .getChannelFor('/topic/tournament/t-9')
            .onRxData(StompFrame(command: 'MESSAGE', body: '{}'));
        await Future<void>.delayed(Duration.zero);
        await subscription.cancel();

        expect(dataSource.destination, '/topic/tournament/t-9');
        expect(arrivals, 1);
      },
    );
  });
}
