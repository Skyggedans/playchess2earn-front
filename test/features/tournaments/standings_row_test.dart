import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/standings_row.dart';

import 'tournament_fixtures.dart';

/// What one row shows once the arena has scored.
void main() {
  testWidgets('the score chips replay what the server actually paid', (
    tester,
  ) async {
    // 2, 2, then 4 — the third is doubled because the streak lit after the
    // second win. The client never recomputes this; it renders what it was
    // told, because only the server knows which multiplier applied.
    // The points total is deliberately not 2 or 4, so the chips are the only
    // thing these finders can be matching.
    await _pumpRow(
      tester,
      standingFixture(lastScores: const [2, 2, 4], points: 8),
    );

    expect(find.text('2'), findsNWidgets(2));
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('a long run collapses the oldest games into a count', (
    tester,
  ) async {
    await _pumpRow(
      tester,
      standingFixture(lastScores: List<int>.filled(12, 2), points: 24),
    );

    expect(find.text('+4'), findsOneWidget);
  });

  testWidgets('a player on a streak is flagged', (tester) async {
    await _pumpRow(tester, standingFixture(isOnFire: true));

    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
  });
}

Future<void> _pumpRow(WidgetTester tester, TournamentStanding standing) async {
  await _pump(
    tester,
    StandingsRow(standing: standing, avatar: const SizedBox(width: 28)),
  );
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
