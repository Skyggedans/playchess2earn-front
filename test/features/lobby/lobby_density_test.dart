import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';

const LobbyRow _row = (
  id: 'g1',
  name: 'kingslayer_x',
  rating: 1840,
  reputation: 92,
  mode: .classic,
  tc: '3+2',
  stake: '25',
  rec: true,
  wait: 42,
  isOnline: true,
  mine: false,
  commission: 0,
  position: 1,
);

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
                  onJoin: (_) {},
                  onClearFilter: null,
                  density: LobbyDensity.forWidth(area),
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

  group('LobbyDensity.forWidth', () {
    test('a wide pane carries every column', () {
      expect(LobbyDensity.forWidth(900), LobbyDensity.full);
      expect(LobbyDensity.forWidth(720), LobbyDensity.full);
    });

    test('a lobby sharing the row with the form goes tight, not to cards', () {
      // 1025px window, side by side: 981 content - 360 form - 22 gap.
      expect(LobbyDensity.forWidth(599), LobbyDensity.tight);
      expect(LobbyDensity.forWidth(560), LobbyDensity.tight);
    });

    test('a phone gets cards', () {
      expect(LobbyDensity.forWidth(559), LobbyDensity.cards);
      expect(LobbyDensity.forWidth(390), LobbyDensity.cards);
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
