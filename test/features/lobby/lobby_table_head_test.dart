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

/// The rank column was the one column of the table with no name over it —
/// `design/home-lobby.jsx:259` writes `#` there, the app left a bare 28px gap.
Future<void> _pump(WidgetTester tester) async {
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
            child: LobbyTable(
              rows: const [_row],
              now: DateTime(2026, 8, 23, 12),
              flashedId: null,
              onJoin: (_) {},
              onBoost: (_) {},
              boostingId: null,
              onClearFilter: null,
              density: LobbyDensity.of(area: 1440, window: 1440),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('the rank column carries a heading', (tester) async {
    await _pump(tester);

    final head = find.descendant(
      of: find.byType(LobbyTable),
      matching: find.text(t.lobby.board.colRank),
    );

    expect(head, findsOneWidget);
  });

  testWidgets('the heading is read as the rank, not as a symbol', (
    tester,
  ) async {
    // A screen reader saying "number sign" over a column of positions says
    // nothing. The glyph is the design's; the label is what it means.
    final handle = tester.ensureSemantics();

    await _pump(tester);

    expect(
      find.bySemanticsLabel(t.lobby.board.colRankSemantics),
      findsOneWidget,
    );

    handle.dispose();
  });
}
