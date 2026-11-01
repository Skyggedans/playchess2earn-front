import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/merge_lobby_update_use_case.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

Game _game({
  String id = 'g1',
  GameVariant variant = GameVariant.classic,
  Duration time = const Duration(minutes: 3),
  Duration increment = const Duration(seconds: 2),
  bool isRecordable = false,
  DateTime? createdAt,
  double commission = 0,
}) => Game.defaults().copyWith(
  id: id,
  variant: variant,
  time: time,
  timeIncrement: increment,
  recordable: isRecordable,
  bet: Money.fromNum(10, isoCode: 'USDT'),
  createdAt: createdAt,
  commission: Money.fromNum(commission, isoCode: 'USDT'),
);

Lobby _lobby(List<Game> content, {LobbySorting? sorting, int number = 0}) =>
    Lobby(
      filteredTopic: '/topic/lobby/filter/1',
      page: Page<Game, LobbySorting>(
        content: content.lock,
        number: number,
        totalPages: number + 1,
        totalElements: content.length,
        sorting: sorting,
      ),
    );

/// Hours ago, so a test reads as the lobby's own Awaiting column.
DateTime _postedAgo(int hours) =>
    DateTime.utc(2026, 11, 1, 12).subtract(Duration(hours: hours));

/// The page came back from a filtered query, but `/topic/lobby` is the
/// unfiltered firehose. Without a check here a game the viewer excluded appears
/// on their board and only a refetch takes it away again.
void main() {
  const merge = MergeLobbyUpdateUseCase();

  test('an update matching the filter lands on the page', () {
    final merged = merge(
      previous: _lobby([]),
      update: _game(variant: .classic),
      pageSize: 16,
      filter: const LobbyFilter(variant: .classic),
    );

    expect(merged?.page.content, hasLength(1));
  });

  test('an update the filter excludes is dropped', () {
    final merged = merge(
      previous: _lobby([]),
      update: _game(variant: .chess960),
      pageSize: 16,
      filter: const LobbyFilter(variant: .classic),
    );

    expect(merged, isNull);
  });

  test('a speed filter reads the whole time control, not the base', () {
    // 3+2 estimates 260s, which is blitz. Reading the base alone calls it
    // bullet, and the frame would land on a board filtered to bullet.
    expect(
      merge(
        previous: _lobby([]),
        update: _game(),
        pageSize: 16,
        filter: const LobbyFilter(speed: .blitz),
      ),
      isNotNull,
    );
    expect(
      merge(
        previous: _lobby([]),
        update: _game(),
        pageSize: 16,
        filter: const LobbyFilter(speed: .bullet),
      ),
      isNull,
    );
  });

  test('an exact time control matches only that control', () {
    expect(
      merge(
        previous: _lobby([]),
        update: _game(),
        pageSize: 16,
        filter: const LobbyFilter(
          time: Duration(minutes: 3),
          timeIncrement: Duration(seconds: 2),
        ),
      ),
      isNotNull,
    );
    expect(
      merge(
        previous: _lobby([]),
        update: _game(time: const Duration(minutes: 5)),
        pageSize: 16,
        filter: const LobbyFilter(time: Duration(minutes: 3)),
      ),
      isNull,
    );
  });

  test('an empty filter lets everything through, as it always did', () {
    expect(
      merge(
        previous: _lobby([]),
        update: _game(variant: .atomic),
        pageSize: 16,
        filter: const LobbyFilter(),
      ),
      isNotNull,
    );
  });
  // Found by the web E2E: black's game was on the page from the REST read,
  // the filtered topic said "posted" once more, and the lobby drew it twice.
  test('a game already on the page is replaced, not drawn twice', () {
    final merged = merge(
      previous: _lobby([_game(id: 'a'), _game(id: 'b')]),
      update: _game(id: 'a', time: const Duration(minutes: 5)),
      pageSize: 16,
    );

    expect(merged?.page.content.map((game) => game.id), ['a', 'b']);
    expect(merged?.page.content.first.time, const Duration(minutes: 5));
    expect(merged?.page.totalElements, 2);
  });

  test('a game on a full page is replaced where it stands', () {
    final merged = merge(
      previous: _lobby([_game(id: 'a'), _game(id: 'b')]),
      update: _game(id: 'a'),
      pageSize: 2,
    );

    expect(merged?.page.content.map((game) => game.id), ['a', 'b']);
  });

  test('a joined game leaves the page, and the count with it', () {
    final merged = merge(
      previous: _lobby([_game(id: 'a'), _game(id: 'b')]),
      update: _game(id: 'a').copyWith(status: .accepted),
      pageSize: 16,
    );

    expect(merged?.page.content.map((game) => game.id), ['b']);
    expect(merged?.page.totalElements, 1);
  });

  test('a withdrawn game leaves the page whatever the filter', () {
    final merged = merge(
      previous: _lobby([_game(id: 'a')]),
      update: _game(id: 'a', variant: .chess960).copyWith(status: .canceled),
      pageSize: 16,
      filter: const LobbyFilter(variant: .classic),
    );

    expect(merged?.page.content, isEmpty);
  });

  test(
    'a game that left the list and was never on the page changes nothing',
    () {
      expect(
        merge(
          previous: _lobby([_game(id: 'a')]),
          update: _game(id: 'z').copyWith(status: .accepted),
          pageSize: 16,
        ),
        isNull,
      );
    },
  );

  test('a new game on a page with room is counted', () {
    final merged = merge(
      previous: _lobby([_game(id: 'a')]),
      update: _game(id: 'b'),
      pageSize: 16,
    );

    expect(merged?.page.content.map((game) => game.id), ['a', 'b']);
    expect(merged?.page.totalElements, 2);
  });

  test('a new game on a full page waits for the next refetch', () {
    expect(
      merge(
        previous: _lobby([_game(id: 'a')]),
        update: _game(id: 'b'),
        pageSize: 1,
      ),
      isNull,
    );
  });

  test('a new game lands where the list ranks it, not at the end', () {
    // The prod lobby, sorted by Newest: games waiting for months, and one
    // posted seconds ago drawn as the last row while it read #1.
    final merged = merge(
      previous: _lobby([
        _game(id: 'old', createdAt: _postedAgo(1980)),
        _game(id: 'older', createdAt: _postedAgo(3932)),
      ], sorting: .newest),
      update: _game(id: 'new', createdAt: _postedAgo(0)),
      pageSize: 16,
    );

    expect(merged?.page.content.map((game) => game.id), [
      'new',
      'old',
      'older',
    ]);
  });

  test('a boost outranks a newer game, as it does on the server', () {
    final merged = merge(
      previous: _lobby([
        _game(id: 'boosted', createdAt: _postedAgo(50), commission: 5),
        _game(id: 'old', createdAt: _postedAgo(40)),
      ], sorting: .newest),
      update: _game(id: 'new', createdAt: _postedAgo(0)),
      pageSize: 16,
    );

    expect(merged?.page.content.map((game) => game.id), [
      'boosted',
      'new',
      'old',
    ]);
  });

  test('a list sorted by longest waiting puts a new game last', () {
    final merged = merge(
      previous: _lobby([
        _game(id: 'older', createdAt: _postedAgo(3932)),
        _game(id: 'old', createdAt: _postedAgo(1980)),
      ], sorting: .awaiting),
      update: _game(id: 'new', createdAt: _postedAgo(0)),
      pageSize: 16,
    );

    expect(merged?.page.content.map((game) => game.id), [
      'older',
      'old',
      'new',
    ]);
  });

  test('a new game ranked above a later page waits for the next refetch', () {
    // Its place is on an earlier page, and the row it pushes onto this one is
    // a row this page has never seen.
    expect(
      merge(
        previous: _lobby(
          [_game(id: 'old', createdAt: _postedAgo(1980))],
          sorting: .newest,
          number: 1,
        ),
        update: _game(id: 'new', createdAt: _postedAgo(0)),
        pageSize: 16,
      ),
      isNull,
    );
  });
}
