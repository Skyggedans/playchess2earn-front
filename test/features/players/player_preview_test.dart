import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_preview.dart';

import 'players_fixtures.dart';

Future<void> _pump(WidgetTester tester, Player subject) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 300, child: PlayerPreview(player: subject)),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('it reports everything the row already knows', (tester) async {
    await _pump(tester, player());

    expect(find.text('winged004'), findsOneWidget);
    expect(find.text('FM'), findsOneWidget);
    expect(find.text('2140'), findsOneWidget);
    expect(find.text('+12'), findsOneWidget);
    expect(find.text('54%'), findsOneWidget);
    expect(find.text('1,284'), findsOneWidget);
    expect(find.text('700'), findsOneWidget);
    expect(find.text('184'), findsOneWidget);
    expect(find.text('400'), findsOneWidget);
  });

  // An unrated player in the selected category is a real state on this screen
  // — the rating-type bar can pick one they have never played.
  testWidgets('an unrated player says so instead of showing a zero', (
    tester,
  ) async {
    await _pump(tester, player(rating: null, trend: 0));

    expect(find.text('—'), findsOneWidget);
    expect(find.text('Unrated in this category'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('a player with no finished games gets a sentence, not an empty '
      'block', (tester) async {
    await _pump(
      tester,
      player(games: 0, wins: 0, draws: 0, losses: 0, winPct: 0, streak: []),
    );

    expect(find.text('No finished games yet'), findsOneWidget);
  });

  testWidgets('a negative trend reads as a loss, not as a gain', (
    tester,
  ) async {
    await _pump(tester, player(trend: -8));

    expect(find.text('-8'), findsOneWidget);
    expect(find.text('+-8'), findsNothing);
  });
}
