import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_hero_block.dart';

import 'tournament_fixtures.dart';

/// A sponsored pool says what the brand did to it (tour2-bits.jsx): the pool
/// it would have been, struck through, beside the pool it is.
void main() {
  testWidgets('a boosted pool strikes through the pool before the boost', (
    tester,
  ) async {
    await _pump(
      tester,
      _funded(tournamentFixture(prize: 1500, sponsorBoost: 500)),
    );

    final base = find.text('1,000');

    expect(base, findsOneWidget);
    expect(
      tester.widget<Text>(base).style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(find.textContaining('1,500'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a pool with no boost strikes nothing', (tester) async {
    await _pump(tester, _funded(tournamentFixture(prize: 1500)));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.style?.decoration == TextDecoration.lineThrough,
      ),
      findsNothing,
    );
  });

  testWidgets('a pool that is all boost has no smaller pool to strike', (
    tester,
  ) async {
    await _pump(tester, tournamentFixture(prize: 500, sponsorBoost: 500));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.style?.decoration == TextDecoration.lineThrough,
      ),
      findsNothing,
    );
  });
}

Tournament _funded(Tournament tournament) =>
    tournament.copyWith(prize: tournament.prize.copyWith(model: .funded));

Future<void> _pump(WidgetTester tester, Tournament tournament) async {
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
