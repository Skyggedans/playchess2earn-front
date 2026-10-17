import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_hero_block.dart';

import 'tournament_fixtures.dart';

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

/// The header says the class once. Rated or casual is already in the facts row
/// ("Arena · Rated"), so only the one thing that row cannot say, a junior
/// event, gets a chip beside the name.
void main() {
  for (final (eventClass, isRated, label) in [
    (EventClass.casual, false, 'Casual'),
    (EventClass.rated, true, 'Rated'),
  ]) {
    testWidgets('the header of a $label event says $label once', (
      tester,
    ) async {
      await _pump(
        tester,
        tournamentFixture().copyWith(eventClass: eventClass, isRated: isRated),
      );

      expect(find.byKey(E2eKeys.eventClassChip('tourney000001')), findsNothing);
      expect(find.textContaining(label), findsOneWidget);
    });
  }

  testWidgets('the header of a youth event shows the Youth chip', (
    tester,
  ) async {
    await _pump(
      tester,
      tournamentFixture().copyWith(eventClass: .youth, isRated: true),
    );

    final chip = find.byKey(E2eKeys.eventClassChip('tourney000001'));

    expect(chip, findsOneWidget);
    expect(
      find.descendant(of: chip, matching: find.text('Youth')),
      findsOneWidget,
    );
  });

  testWidgets('a server that sends no class gets no chip in the header', (
    tester,
  ) async {
    await _pump(tester, tournamentFixture());

    expect(find.byKey(E2eKeys.eventClassChip('tourney000001')), findsNothing);
  });
}
