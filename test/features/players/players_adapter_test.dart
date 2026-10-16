import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/players/integration/players_adapter.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

import 'players_fixtures.dart';

class _RecordingPlayers implements PlayersRepository {
  final List<({int pageSize, String? search})> asked = [];

  @override
  Future<Players> getPlayers({
    required int pageNumber,
    required int pageSize,
    PlayersSorting? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  }) async {
    asked.add((pageSize: pageSize, search: filter?.search));

    return Players(
      page: Page<Player, PlayersSort>(
        content: IList([
          player(id: 1, nickname: 'anna.berg'),
          player(id: 2, nickname: 'anders'),
        ]),
        number: 0,
        totalPages: 1,
        totalElements: 2,
      ),
    );
  }

  @override
  Future<PlayersStats> getStats() => throw UnimplementedError();

  @override
  Future<PlayersTopEarners> getTopEarners() => throw UnimplementedError();
}

/// Answers every request after a pause, the way a network does, and honours a
/// cancelled token the way Dio's own adapters do.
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

    const sort = {'empty': true, 'sorted': false, 'unsorted': true};

    return ResponseBody.fromString(
      jsonEncode({
        'page': {
          'totalPages': 1,
          'totalElements': 1,
          'content': [
            {
              'id': 7,
              'nickname': 'anna.berg',
              'games': 0,
              'wins': 0,
              'draws': 0,
              'losses': 0,
              'winPct': 0,
              'presence': 'OFFLINE',
              'following': false,
            },
          ],
          'pageable': {
            'pageNumber': 0,
            'pageSize': 8,
            'offset': 0,
            'paged': true,
            'unpaged': false,
            'sort': sort,
          },
          'empty': false,
          'first': true,
          'last': true,
          'number': 0,
          'numberOfElements': 1,
          'size': 8,
          'sort': sort,
        },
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

final _searchProvider = FutureProvider.family<List<PlayerSuggestion>, String>(
  (ref, query) => searchPlayerNicknames(ref, query),
);

void main() {
  test('a query asks the players list for eight, searched by it', () async {
    final players = _RecordingPlayers();
    final container = ProviderContainer(
      overrides: [playersRepositoryProvider.overrideWith((ref) => players)],
    );
    addTearDown(container.dispose);

    final found = await container.read(_searchProvider('an').future);

    expect(players.asked, [(pageSize: 8, search: 'an')]);
    expect(found.map((s) => s.nickname), ['anna.berg', 'anders']);
    expect(found.first.avatarUrl, isNull);
  });

  test('suggestions come back from a real repository, whose request is not '
      'cancelled while the search is still waiting for it', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://e2e.invalid'))
      ..httpClientAdapter = _SlowServer();
    final container = ProviderContainer(
      overrides: [authorizedDioProvider.overrideWithValue(dio)],
    );
    addTearDown(container.dispose);

    // A cancelled request is retried by the provider and cancelled again, so
    // the failure shows as a wait that never ends, not as an error.
    final found = await container
        .read(_searchProvider('an').future)
        .timeout(
          const Duration(seconds: 3),
          onTimeout: () => fail(
            'no suggestions in 3 s: the repository was disposed under the '
            'request, which Dio ended with "request cancelled"',
          ),
        );

    expect(found.map((s) => s.nickname), ['anna.berg']);
  });
}
