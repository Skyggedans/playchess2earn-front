import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/watch/application/providers.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_query.dart';

/// Answers every request with a canned body, and remembers the paths asked for.
class _StubAdapter implements HttpClientAdapter {
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);

    final body = options.uri.path.endsWith('/highlights')
        ? {
            'topPools': [
              {
                'rank': 1,
                'gameId': 'g1',
                'whiteNickname': 'kingslayer_x',
                'blackNickname': 'angryswan732',
                'variant': 'CLASSIC',
                'pool': 2140.0,
                'live': true,
              },
            ],
            'topEarners': [
              {
                'rank': 1,
                'userId': 7,
                'nickname': 'zugzwang_zoe',
                'games': 14,
                'wins': 11,
                'profit': 412.0,
              },
            ],
          }
        : {'items': <Object>[], 'total': 0, 'page': 0, 'size': 24};

    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ProviderContainer _container(_StubAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;

  final container = ProviderContainer(
    overrides: [dioProvider.overrideWith((ref) => dio)],
  );

  addTearDown(container.dispose);

  return container;
}

void main() {
  group('the hub reaches the server at all', () {
    // The regression: the repository owns a CancelToken it cancels on dispose,
    // and it is auto-disposed. Read rather than watched, it was disposed the
    // instant it had been handed over — cancelling the request it was made for,
    // so the rail rendered its error state having issued nothing.
    test('the rail survives its own repository', () async {
      final adapter = _StubAdapter();
      final container = _container(adapter);

      // A listener, because that is what a mounted page is: without one the
      // provider is disposed the moment it is read, and the test would be
      // measuring its own teardown rather than the bug.
      container.listen(watchHighlightsProvider, (_, _) {});

      final highlights = await container.read(watchHighlightsProvider.future);

      expect(adapter.paths, ['/games/highlights']);
      expect(highlights.topPools.single.gameId, 'g1');
      expect(highlights.topEarners.single.winPercent, 79);
    });

    test('a filtered grid page does too', () async {
      final adapter = _StubAdapter();
      final container = _container(adapter);
      final page = watchLiveGamesProvider(const WatchQuery(pool: .large));

      container.listen(page, (_, _) {});

      final games = await container.read(page.future);

      expect(adapter.paths, ['/games/live']);
      expect(games, isEmpty);
    });
  });
}
