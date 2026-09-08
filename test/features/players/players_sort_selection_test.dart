import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';

/// The two sort controls disagree about direction on purpose, so both are
/// pinned: the dropdown always means "most first", and only a header click can
/// produce ascending.
void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  PlayersSortSelection notifier() =>
      container.read(playersSortSelectionProvider.notifier);

  PlayersSorting current() => container.read(playersSortSelectionProvider);

  test('the board opens on the biggest winners', () {
    expect(current().key, PlayersSort.earned);
    expect(current().isAscending, isFalse);
  });

  test('picking from the dropdown always sorts descending', () {
    notifier().toggle(PlayersSort.rating);
    notifier().toggle(PlayersSort.rating);

    expect(current().isAscending, isTrue);

    notifier().select(PlayersSort.rating);

    expect(current().isAscending, isFalse);
  });

  test('clicking the active header flips the direction', () {
    notifier().toggle(PlayersSort.earned);

    expect(current(), (key: PlayersSort.earned, isAscending: true));

    notifier().toggle(PlayersSort.earned);

    expect(current(), (key: PlayersSort.earned, isAscending: false));
  });

  test('clicking a different header starts it descending', () {
    notifier().toggle(PlayersSort.earned);
    notifier().toggle(PlayersSort.rating);

    expect(current(), (key: PlayersSort.rating, isAscending: false));
  });

  test('every value carries the wire name the endpoint accepts', () {
    expect(PlayersSort.values.map((s) => s.wire), [
      'earned',
      'rating',
      'winPct',
      'games',
      'joinedAt',
    ]);
  });
}
