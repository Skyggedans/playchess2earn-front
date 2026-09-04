import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_hero_block.dart';

import 'tournament_fixtures.dart';

/// The header's clock has to move on its own.
///
/// Folding the arena's frames into the page fixed the numbers but not the
/// second hand: frames arrive every few seconds, and a tournament that has not
/// started yet is sent none at all. The server's stamp stays the truth and the
/// local tick only carries it forward.
void main() {
  testWidgets('the countdown moves between broadcasts', (tester) async {
    await _pump(tester, tournamentFixture());

    expect(find.text('39:59'), findsNothing);

    await tester.pump(const Duration(seconds: 1));

    // 40 minutes to the end at the server's stamp, one second spent locally.
    expect(find.text('39:59'), findsOneWidget);
  });

  testWidgets(
    'a fresher stamp resets the local tick rather than adding to it',
    (tester) async {
      await _pump(tester, tournamentFixture());
      await tester.pump(const Duration(seconds: 5));

      // The same arena, five seconds later by the server's clock: the answer is
      // the server's remainder, not the server's plus the five already counted.
      await _pump(
        tester,
        tournamentFixture(
          serverNow: fixtureNow.add(const Duration(seconds: 5)),
        ),
      );

      expect(find.text('40:00'), findsOneWidget);
    },
  );
}

Future<void> _pump(WidgetTester tester, Tournament tournament) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: TournamentHeroBlock(
                tournament: tournament,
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
