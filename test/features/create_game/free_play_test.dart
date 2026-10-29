import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';

ProviderContainer _container({required bool isRealMoneyAllowed}) {
  final container = ProviderContainer(
    overrides: [
      isRealMoneyAllowedProvider.overrideWithValue(isRealMoneyAllowed),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

void main() {
  test('an ordinary region opens the form at the usual stake', () {
    final draft = _container(
      isRealMoneyAllowed: true,
    ).read(newGameDraftProvider);

    expect(draft.bet.isZero, isFalse);
  });

  /// The one injection point. Everything downstream already degrades correctly
  /// at a zero stake — the insufficient-funds notice cannot fire, recording
  /// goes back to optional — so seeding the draft is the whole fix.
  test('a free-play region opens the form at a zero stake', () {
    final draft = _container(
      isRealMoneyAllowed: false,
    ).read(newGameDraftProvider);

    expect(draft.bet.isZero, isTrue);
  });

  test('resetting the form in a free-play region stays free', () {
    final container = _container(isRealMoneyAllowed: false);

    container.read(newGameDraftProvider.notifier).reset();

    expect(container.read(newGameDraftProvider).bet.isZero, isTrue);
  });

  test('a free draft is unstaked, which is what keeps recording optional', () {
    final free = _container(
      isRealMoneyAllowed: false,
    ).read(newGameDraftProvider);
    final staked = _container(
      isRealMoneyAllowed: true,
    ).read(newGameDraftProvider);

    expect(free.bet.isZero, isTrue);
    expect(staked.bet.isZero, isFalse);
  });

  /// A free game must not turn a camera on unasked, and a staked one opens on
  /// the record. Either stays the creator's to flip.
  test('a fresh draft is Full when staked and Off when free', () {
    final staked = _container(
      isRealMoneyAllowed: true,
    ).read(newGameDraftProvider);
    final free = _container(
      isRealMoneyAllowed: false,
    ).read(newGameDraftProvider);

    expect(staked.recordable, isTrue);
    expect(free.recordable, isFalse);
  });
}
