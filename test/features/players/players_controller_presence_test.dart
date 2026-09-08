import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_presence.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';

import 'players_fixtures.dart';

/// A presence frame patches the rows in place.
///
/// The whole reason the ticker exists is that a dot can go gold without the
/// list flickering under the reader — so what is pinned here is that a frame
/// costs no request, and a frame carrying nothing new costs no rebuild either.
class _CountingRepository implements PlayersRepository {
  _CountingRepository(this._rows);

  final List<Player> _rows;
  int calls = 0;

  @override
  Future<Players> getPlayers({
    required int pageNumber,
    required int pageSize,
    PlayersSorting? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  }) async {
    calls++;

    return Players(
      page: Page(
        totalPages: 1,
        totalElements: _rows.length,
        content: _rows.toIList(),
        number: 0,
        sorting: null,
      ),
    );
  }

  @override
  Future<PlayersStats> getStats() async =>
      const PlayersStats(total: 0, online: 0);

  @override
  Future<PlayersTopEarners> getTopEarners() async =>
      PlayersTopEarners(period: 'week', rows: const IListConst([]));
}

void main() {
  late _CountingRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _CountingRepository([
      player(id: 1, nickname: 'zugzwang_zoe', presence: .offline),
      player(id: 2, nickname: 'rook_lift', presence: .online),
    ]);
    container = ProviderContainer(
      overrides: [playersRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  Future<List<Player>> rows() async {
    final players = await container.read(playersControllerProvider.future);

    return players.page.content.toList();
  }

  /// What the page does when a frame arrives.
  void push(IMap<int, PlayerPresenceUpdate> updates) {
    container.read(playersControllerProvider.notifier).applyPresence(updates);
    container.read(selectedPlayerProvider.notifier).refreshFromPage();
  }

  test('a frame moves a row without refetching the page', () async {
    await rows();

    expect(repository.calls, 1);

    push({1: (presence: PlayerPresence.playing, gameId: 'g1')}.lock);

    final patched = await rows();

    expect(repository.calls, 1);
    expect(patched.first.presence, PlayerPresence.playing);
    expect(patched.first.currentGameId, 'g1');
  });

  test('rows the frame does not mention are left alone', () async {
    await rows();

    push({1: (presence: PlayerPresence.idle, gameId: null)}.lock);

    final patched = await rows();

    expect(patched[1].presence, PlayerPresence.online);
  });

  test('a frame that changes nothing emits no new state', () async {
    await rows();

    final before = container.read(playersControllerProvider);

    push({2: (presence: PlayerPresence.online, gameId: null)}.lock);

    expect(
      identical(container.read(playersControllerProvider), before),
      isTrue,
    );
  });

  test('a player who leaves the board loses the game to watch', () async {
    await rows();

    push({1: (presence: PlayerPresence.playing, gameId: 'g1')}.lock);
    push({1: (presence: PlayerPresence.online, gameId: null)}.lock);

    final patched = await rows();

    expect(patched.first.presence, PlayerPresence.online);
    expect(patched.first.currentGameId, isNull);
  });

  test('the open panel is patched with its row', () async {
    final loaded = await rows();

    container.read(selectedPlayerProvider.notifier).select(loaded.first);

    push({1: (presence: PlayerPresence.playing, gameId: 'g1')}.lock);

    expect(
      container.read(selectedPlayerProvider)?.presence,
      PlayerPresence.playing,
    );
  });
}
