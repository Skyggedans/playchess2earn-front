import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_position_block.dart';

import 'tournament_fixtures.dart';

/// What the viewer's own block claims about their prospects.
void main() {
  testWidgets('my position shows the prize when the viewer is in the zone', (
    tester,
  ) async {
    await _pumpPosition(tester, meFixture(prize: 250));

    expect(find.text('On course for'.toUpperCase()), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
  });

  testWidgets('my position shows the gap the server computed, not a guess', (
    tester,
  ) async {
    await _pumpPosition(tester, meFixture(pointsToPrizeZone: 7));

    expect(find.text('To reach the prizes'.toUpperCase()), findsOneWidget);
    expect(find.text('7 pts'), findsOneWidget);
  });

  testWidgets('my position claims nothing when there is no prize zone', (
    tester,
  ) async {
    await _pumpPosition(tester, meFixture());

    expect(find.text('To reach the prizes'.toUpperCase()), findsNothing);
    expect(find.text('On course for'.toUpperCase()), findsNothing);
  });
}

Future<void> _pumpPosition(WidgetTester tester, TournamentMe me) async {
  await _pump(tester, MyPositionBlock(tournament: tournamentFixture(me: me)));
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
