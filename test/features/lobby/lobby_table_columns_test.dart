import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';

const LobbyRow _theirs = (
  id: 'g1',
  name: 'A K',
  title: null,
  backerBadgeLabel: null,
  backerBadgeIcon: null,
  rating: 1318,
  reputation: 80,
  mode: .classic,
  tc: '3+2',
  stake: '0',
  rec: true,
  wait: 7128000,
  isOnline: false,
  lastSeen: null,
  mine: false,
  commission: 0,
  position: 1,
);

const LobbyRow _mine = (
  id: 'g2',
  name: 'Moykin',
  title: null,
  backerBadgeLabel: null,
  backerBadgeIcon: null,
  rating: 1726,
  reputation: 80,
  mode: .classic,
  tc: '3+2',
  stake: '0',
  rec: false,
  wait: 10,
  isOnline: true,
  lastSeen: null,
  mine: true,
  commission: 0,
  position: 2,
);

/// The prod lobby on a wide desktop: somebody else's game over your own.
Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1100, 900);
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
              rows: const [_theirs, _mine],
              now: DateTime(2026, 11, 1, 12),
              flashedId: null,
              onJoin: (_) {},
              onBoost: (_) {},
              boostingId: null,
              onClearFilter: null,
              density: LobbyDensity.of(area: 1100, window: 1440),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('your own row starts its cells where every other row does', (
    tester,
  ) async {
    // Its yellow edge is a border, and a border insets the content: every cell
    // of your row sat to the right of the same cell one row up.
    await _pump(tester);

    final modes = find.byType(ModeCell);
    final waits = find.byType(WaitCell);

    expect(tester.getTopLeft(modes.last).dx, tester.getTopLeft(modes.first).dx);
    expect(tester.getTopLeft(waits.last).dx, tester.getTopLeft(waits.first).dx);
  });

  testWidgets('the mode stops short of the awaiting column', (tester) async {
    // "Classic Chess 3+2" ran to the column's edge, so the Awaiting dot sat
    // against the time control as if it were part of it.
    await _pump(tester);

    final timeControl = tester.getTopRight(find.text('3+2').first).dx;
    final awaiting = tester.getTopLeft(find.byType(WaitCell).first).dx;

    expect(awaiting - timeControl, greaterThanOrEqualTo(8));
  });
}
