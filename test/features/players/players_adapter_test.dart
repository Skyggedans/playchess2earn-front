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
}
