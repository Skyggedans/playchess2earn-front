import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/standings_row.dart';

/// The audit measured the standings row overflowing by 179 px inside its card
/// on a 390 px phone, because the per-game score chips were drawn at any width.
/// These pin the fix at the rung, and — more importantly — pin the overflow
/// itself: a RenderFlex overflow is a test failure, so the row cannot silently
/// go back to not fitting.
const _standing = TournamentStanding(
  rank: 9,
  userId: 42,
  nickname: 'grasevandir',
  rating: 1834,
  reputation: 90,
  points: 17,
  gamesPlayed: 8,
  isOnFire: true,
  // A full arena run: eight games, which is the widest the chips ever get.
  lastScores: [4, 4, 4, 4, 4, 4, 4, 4],
  prize: 120,
  isMe: false,
);

/// The row decides on its own area, so that is what the test varies — inside a
/// card on a 390 px phone the real area is 318, not 390.
Future<void> _pumpAt(WidgetTester tester, double area) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: .topLeft,
            child: SizedBox(
              width: area,
              child: const StandingsRow(
                standing: _standing,
                avatar: SizedBox(width: 26, height: 26),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// Every chip draws a bare `4`, and nothing else on the row does — the rank is
/// 9, the points 17, the rating 1834 and the prize 120.
int _scoreChips(WidgetTester tester) => find.text('4').evaluate().length;

void main() {
  testWidgets('a phone-width row drops the per-game scores', (tester) async {
    await _pumpAt(tester, 318);

    expect(_scoreChips(tester), 0);
  });

  testWidgets('a desktop-width row keeps them', (tester) async {
    await _pumpAt(tester, 900);

    expect(_scoreChips(tester), 8);
  });

  testWidgets('the row fits the real phone area it used to overflow', (
    tester,
  ) async {
    // 390 phone − 16 gutter × 2 − 20 card padding × 2 = 318.
    await _pumpAt(tester, 318);

    expect(tester.takeException(), isNull);
  });

  testWidgets('and still fits the narrower phone', (tester) async {
    // 360 phone through the same subtractions.
    await _pumpAt(tester, 288);

    expect(tester.takeException(), isNull);
  });
}
