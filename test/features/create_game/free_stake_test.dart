import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';

/// A free game has to be reachable without knowing the stake field takes a
/// zero (EG-720): a newcomer with an empty wallet met a form staked at 10 whose
/// only action was "Add funds".
void main() {
  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [isRealMoneyAllowedProvider.overrideWithValue(true)],
    );

    addTearDown(container.dispose);

    return container;
  }

  Money usdt(num amount) => Money.fromNum(amount, isoCode: 'USDT');

  test('an untouched draft the balance cannot cover opens free and '
      'unrecorded', () {
    final scope = container();

    scope.read(newGameDraftProvider.notifier).fitBalance(0);

    final draft = scope.read(newGameDraftProvider);

    expect(draft.bet.isZero, isTrue);
    expect(draft.recordable, isFalse);
  });

  test('a balance that covers the default stake leaves it alone', () {
    final scope = container();

    scope.read(newGameDraftProvider.notifier).fitBalance(50);

    expect(scope.read(newGameDraftProvider).bet, usdt(10));
  });

  test('a stake the player set is theirs, whatever the balance', () {
    final scope = container();
    final notifier = scope.read(newGameDraftProvider.notifier);

    notifier.update(scope.read(newGameDraftProvider).copyWith(bet: usdt(25)));
    notifier.fitBalance(0);

    expect(scope.read(newGameDraftProvider).bet, usdt(25));
  });

  test('asking for a free game zeroes the stake and turns recording '
      'off', () {
    final scope = container();

    scope.read(newGameDraftProvider.notifier).playFree();

    final draft = scope.read(newGameDraftProvider);

    expect(draft.bet.isZero, isTrue);
    expect(draft.recordable, isFalse);
  });

  testWidgets('the stake presets open with Free, which sets a zero stake', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Game? updated;

    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 460,
              child: BalanceAndStakeSection(
                game: Game.defaults().copyWith(bet: usdt(10)),
                onGameUpdated: (game) => updated = game,
                balance: 0,
                onAddFunds: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Free'));
    await tester.pump();

    expect(updated?.bet.isZero, isTrue);
  });
}
