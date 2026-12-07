import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';

const LobbyRow _row = (
  id: 'g1',
  name: 'kingslayer_x',
  title: null,
  backerBadgeLabel: null,
  backerBadgeIcon: null,
  rating: 1840,
  reputation: 92,
  mode: .classic,
  tc: '3+2',
  stake: '25',
  rec: true,
  wait: 42,
  isOnline: true,
  lastSeen: null,
  mine: false,
  commission: 0,
  position: 1,
);

final _now = DateTime(2026, 8, 23, 12);

/// The table is given a known area — the width it actually decides on.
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
          body: SingleChildScrollView(
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: area,
                child: LobbyTable(
                  rows: const [_row],
                  now: _now,
                  flashedId: null,
                  onJoin: (_) {},
                  onBoost: (_) {},
                  boostingId: null,
                  onClearFilter: null,
                  density: LobbyDensity.of(area: area, window: 1440),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  final board = t.lobby.board;

  group('LobbyDensity.of', () {
    test('a wide pane carries every column', () {
      expect(LobbyDensity.of(area: 900, window: 1440), LobbyDensity.full);
      expect(LobbyDensity.of(area: 720, window: 1440), LobbyDensity.full);
    });

    test('a lobby sharing the row with the form goes tight, not to cards', () {
      // 1025px window, side by side: 981 content - 360 form - 22 gap. The area
      // rule is what keeps a readable table in that column.
      expect(LobbyDensity.of(area: 599, window: 1025), LobbyDensity.tight);
      expect(LobbyDensity.of(area: 560, window: 1025), LobbyDensity.tight);
    });

    test('a phone gets cards', () {
      expect(LobbyDensity.of(area: 559, window: 1440), LobbyDensity.cards);
      expect(LobbyDensity.of(area: 390, window: 390), LobbyDensity.cards);
    });

    test('a tablet gets cards however much room the board has', () {
      // The bench this fixes: on an iPad the mockup rebuilds the row itself,
      // so the page tier decides — not the room the board happens to get.
      // Reading the area alone drew a seven-column table here.
      //
      // Both arguments are logical widths, the way the caller reads them off
      // `MediaQuery` and a `LayoutBuilder`: an 834 iPad arrives as 695.
      expect(LobbyDensity.of(area: 636, window: 834 / 1.2), LobbyDensity.cards);
      expect(
        LobbyDensity.of(area: 820, window: Breakpoints.tablet),
        LobbyDensity.cards,
      );
    });

    test('one pixel above the tablet rung the area decides again', () {
      expect(
        LobbyDensity.of(area: 820, window: Breakpoints.tablet + 1),
        LobbyDensity.full,
      );
    });
  });

  testWidgets('the full table shows reputation and video', (tester) async {
    await _pumpAt(tester, 900);

    expect(find.text(board.colReputation.toUpperCase()), findsOneWidget);
    expect(find.text(board.colVideo.toUpperCase()), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tight table drops them and still fits', (tester) async {
    await _pumpAt(tester, 599);

    expect(find.text(board.colReputation.toUpperCase()), findsNothing);
    expect(find.text(board.colVideo.toUpperCase()), findsNothing);

    // What the row is actually for survives the squeeze.
    expect(find.text(board.colPlayer.toUpperCase()), findsOneWidget);
    expect(find.text(board.colStake.toUpperCase()), findsOneWidget);
    expect(find.text('kingslayer_x'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tight table survives its narrowest width', (tester) async {
    await _pumpAt(tester, 560);

    expect(tester.takeException(), isNull);
  });
}
