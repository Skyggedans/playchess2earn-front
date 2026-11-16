import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_progress_block.dart';

import 'tournament_fixtures.dart';

/// The arena timeline now stands on the page in every phase (EG-751), so
/// each phase has to read as itself: a countdown before the start, a full
/// bar once it is over, and an empty one — not a half-run clock — for an
/// arena that never ran.
void main() {
  testWidgets('before the start it counts down to the first pairing', (
    tester,
  ) async {
    final tournament = tournamentFixture(status: .scheduled).copyWith(
      startsAt: fixtureNow.add(const Duration(minutes: 12, seconds: 5)),
      endsAt: fixtureNow.add(const Duration(minutes: 72, seconds: 5)),
    );

    await _pump(tester, tournament);

    expect(find.text('Not started yet'), findsOneWidget);
    expect(find.text('Starts in 12:05'), findsOneWidget);
    expect(_progress(tester), 0);
  });

  testWidgets('a finished arena shows the whole bar and no countdown', (
    tester,
  ) async {
    // Finished a little early: the clock alone would leave the bar short.
    final tournament = tournamentFixture(status: .completed);

    await _pump(tester, tournament);

    expect(find.text('Arena over'), findsOneWidget);
    expect(find.textContaining(':'), findsNothing);
    expect(_progress(tester), 1);
  });

  testWidgets('a cancelled arena says so and claims no progress', (
    tester,
  ) async {
    final tournament = tournamentFixture(status: .canceled);

    await _pump(tester, tournament);

    expect(find.text('Arena canceled'), findsOneWidget);
    expect(_progress(tester), 0);
  });

  testWidgets('an entrant of an arena that is over is not told a pairing is '
      'on its way', (tester) async {
    final tournament = tournamentFixture(
      status: .completed,
      me: meFixture().copyWith(gamesPlayed: 0),
    );

    await _pump(tester, tournament);

    expect(find.text('Your first pairing is on its way'), findsNothing);
  });
}

double? _progress(WidgetTester tester) => tester
    .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
    .value;

Future<void> _pump(WidgetTester tester, Tournament tournament) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(body: ArenaProgressBlock(tournament: tournament)),
      ),
    ),
  );
}
