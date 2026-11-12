import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_hero_block.dart';

import 'tournament_fixtures.dart';

/// The header's three facts — what it pays, how long is left, who is here —
/// as three tiles. The people were a chip reading `254 / 400`, and the
/// spectators were only in the sponsor's panel.
void main() {
  testWidgets('counts the players, and the people on the page', (tester) async {
    await _pump(tester, tournamentFixture(playerCount: 254, chatOnline: 12));

    expect(find.text('PLAYERS'), findsOneWidget);
    expect(find.text('254'), findsOneWidget);
    expect(find.text('of 400 · 12 here now'), findsOneWidget);
  });

  testWidgets('counts the spectators while the arena runs', (tester) async {
    await _pump(
      tester,
      tournamentFixture(playerCount: 254, chatOnline: 12),
      viewersNow: 37,
    );

    expect(find.text('37 watching the boards'), findsOneWidget);
  });

  testWidgets('says nothing about spectators when there are none', (
    tester,
  ) async {
    await _pump(tester, tournamentFixture(playerCount: 3), viewersNow: 0);

    expect(find.text('of 400'), findsOneWidget);
    expect(find.textContaining('watching'), findsNothing);
  });

  testWidgets('says what each paid place gets', (tester) async {
    final base = tournamentFixture(prize: 100);

    await _pump(
      tester,
      base.copyWith(
        prize: base.prize.copyWith(
          model: .funded,
          places: const [
            TournamentPrizePlace(
              place: 1,
              amount: 50,
              sponsorBoost: 0,
              isPaid: false,
            ),
            TournamentPrizePlace(
              place: 2,
              amount: 30,
              sponsorBoost: 0,
              isPaid: false,
            ),
          ],
        ),
      ),
    );

    expect(find.text('1st 50 · 2nd 30'), findsOneWidget);
  });

  testWidgets('turns the clock red for the last two minutes', (tester) async {
    final base = tournamentFixture();

    await _pump(
      tester,
      base.copyWith(
        endsAt: base.serverNow.add(const Duration(minutes: 1, seconds: 30)),
      ),
    );

    expect(tester.widget<Text>(find.text('01:30')).style?.color, Palette.red);

    await _pump(tester, base);

    expect(
      tester.widget<Text>(find.text('40:00')).style?.color,
      isNot(Palette.red),
    );
  });
}

Future<void> _pump(
  WidgetTester tester,
  Tournament tournament, {
  int? viewersNow,
}) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: TournamentHeroBlock(
                tournament: tournament,
                viewersNow: viewersNow,
                cta: const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}
