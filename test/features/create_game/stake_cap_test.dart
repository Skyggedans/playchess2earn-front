import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';

void main() {
  Game game({required num bet}) =>
      Game.defaults().copyWith(bet: Money.fromNum(bet, isoCode: 'USDT'));

  Future<void> pump(
    WidgetTester tester,
    Game draft, {
    double? stakeCapUsd,
    void Function(Game)? onUpdated,
  }) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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
                game: draft,
                onGameUpdated: onUpdated ?? (_) {},
                balance: 120,
                onAddFunds: (_) {},
                stakeCapUsd: stakeCapUsd,
                onReviewLimits: () {},
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  double _presetOpacity(WidgetTester tester, String label) => tester
      .widget<Opacity>(
        find
            .ancestor(of: find.text(label), matching: find.byType(Opacity))
            .first,
      )
      .opacity;

  testWidgets('with no cap set every preset is live', (tester) async {
    await pump(tester, game(bet: 5));

    expect(find.byType(RgStakeCapNotice), findsNothing);
    expect(
      find.ancestor(of: find.text('25'), matching: find.byType(Opacity)),
      findsNothing,
    );
  });

  testWidgets('a preset above the cap is locked rather than hidden', (
    tester,
  ) async {
    await pump(tester, game(bet: 5), stakeCapUsd: 10);

    // Seeing the cap hold is the point of having set one.
    expect(find.text('25'), findsOneWidget);
    expect(_presetOpacity(tester, '25'), lessThan(1));
  });

  testWidgets('a locked preset names the cap it is over', (tester) async {
    await pump(tester, game(bet: 5), stakeCapUsd: 10);

    expect(find.byTooltip(r'Above your $10 stake limit'), findsOneWidget);
  });

  testWidgets('a locked preset does not change the stake when tapped', (
    tester,
  ) async {
    Game? updated;

    await pump(
      tester,
      game(bet: 5),
      stakeCapUsd: 10,
      onUpdated: (next) => updated = next,
    );

    await tester.tap(find.text('25'));
    await tester.pumpAndSettle();

    expect(updated, isNull);
  });

  testWidgets('a stake over the cap explains itself and offers the cap', (
    tester,
  ) async {
    await pump(tester, game(bet: 50), stakeCapUsd: 25);

    expect(find.byType(RgStakeCapNotice), findsOneWidget);
    expect(
      find.textContaining(r'$25 is your per-game stake cap'),
      findsOneWidget,
    );
    expect(find.text(r'Stake $25 instead'), findsOneWidget);
  });

  testWidgets('taking the offer drops the stake to the cap', (tester) async {
    Game? updated;

    await pump(
      tester,
      game(bet: 50),
      stakeCapUsd: 25,
      onUpdated: (next) => updated = next,
    );

    await tester.tap(find.text(r'Stake $25 instead'));
    await tester.pumpAndSettle();

    expect(updated?.betAmount, 25);
  });

  testWidgets('a stake at the cap is not over it', (tester) async {
    await pump(tester, game(bet: 25), stakeCapUsd: 25);

    expect(find.byType(RgStakeCapNotice), findsNothing);
  });
}
