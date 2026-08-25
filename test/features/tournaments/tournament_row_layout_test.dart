import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_row.dart';

final _serverNow = DateTime.utc(2026, 8, 25, 3);

final _card = TournamentCard(
  id: 'arena-1',
  name: 'Sunday Blitz',
  slug: 'arena-1',
  visibility: .public,
  status: .scheduled,
  source: .platform,
  variant: .classic,
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 2000,
  startsAt: _serverNow.add(const Duration(hours: 2)),
  endsAt: _serverNow.add(const Duration(hours: 3)),
  durationMins: 60,
  playerCount: 64,
  maxPlayers: 200,
  prizeModel: .free,
  entryFee: 5,
  prizePool: 1200,
  prizes: const [],
  minReputation: 0,
  recordingMode: .off,
  isRated: true,
  isJoined: false,
  isReminded: false,
  serverNow: _serverNow,
);

/// The compact body draws the speed glyph a notch smaller than the full row —
/// the cheapest honest signal for which of the two branches rendered.
double _glyphSize(WidgetTester tester) =>
    tester.widget<Icon>(find.byIcon(SpeedGlyph.iconFor(.blitz))).size!;

/// The row is given a known *area*, not a known window: that is the width it
/// actually decides on, and the difference is the point of the change.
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
              child: TournamentRow(card: _card, onTap: () {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('a laptop-wide area gets the full eight-column row', (
    tester,
  ) async {
    await _pumpAt(tester, 1000);

    expect(_glyphSize(tester), 18);
  });

  testWidgets('a phone gets the card body', (tester) async {
    await _pumpAt(tester, 390);

    expect(_glyphSize(tester), 16);
  });

  testWidgets('the switch happens at the phone rung, not at 1200', (
    tester,
  ) async {
    // The row is padded, so the branch flips a little above the rung itself —
    // what matters is that a 900px area is no longer treated as a phone.
    await _pumpAt(tester, Breakpoints.phone);

    expect(_glyphSize(tester), 16);

    await _pumpAt(tester, 900);

    expect(_glyphSize(tester), 18);
  });
}
