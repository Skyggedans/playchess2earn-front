import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/domain/fair_play_default.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';

Game _draft({required num bet, required bool recordable}) =>
    Game.defaults().copyWith(
      bet: Money.fromNum(bet, isoCode: 'USDT'),
      recordable: recordable,
    );

/// Full is the default once a stake is set and Off while the game is free, but
/// only as the stake crosses zero: a new amount on the same side of zero leaves
/// fair play as it is. The draft stops applying the default once the creator
/// has chosen, which `fair_play_choice_test.dart` pins.
void main() {
  test('a stake set on a free draft turns Full on', () {
    final next = withFairPlayDefault(
      _draft(bet: 0, recordable: false),
      _draft(bet: 10, recordable: false),
    );

    expect(next.recordable, isTrue);
  });

  test('a stake taken back to zero turns Full off', () {
    final next = withFairPlayDefault(
      _draft(bet: 10, recordable: true),
      _draft(bet: 0, recordable: true),
    );

    expect(next.recordable, isFalse);
  });

  test('a choice made at a stake survives a new amount', () {
    final next = withFairPlayDefault(
      _draft(bet: 10, recordable: false),
      _draft(bet: 20, recordable: false),
    );

    expect(next.recordable, isFalse);
  });

  test('the form draft applies the default as its stake changes', () {
    // A staked draft opens Full; the creator then takes the stake to zero.
    final container = ProviderContainer(
      overrides: [isRealMoneyAllowedProvider.overrideWithValue(true)],
    );

    addTearDown(container.dispose);

    final staked = container.read(newGameDraftProvider);

    container
        .read(newGameDraftProvider.notifier)
        .update(staked.copyWith(bet: Money.fromNum(0, isoCode: 'USDT')));

    expect(staked.recordable, isTrue);
    expect(container.read(newGameDraftProvider).recordable, isFalse);
  });

  test("another game's terms keep their own recording choice", () {
    // "Find a new game" after an abort hands over the aborted game's terms: a
    // staked Off game must be looked for as Off, whatever the draft held.
    final container = ProviderContainer(
      overrides: [isRealMoneyAllowedProvider.overrideWithValue(false)],
    );

    addTearDown(container.dispose);

    container
        .read(newGameDraftProvider.notifier)
        .replace(_draft(bet: 10, recordable: false));

    expect(container.read(newGameDraftProvider).recordable, isFalse);
  });
}
