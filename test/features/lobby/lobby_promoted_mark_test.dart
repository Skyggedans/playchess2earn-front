import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_game_card.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';

LobbyRow _row({required String id, double commission = 0}) => (
  id: id,
  name: 'player_$id',
  title: null,
  backerBadgeLabel: null,
  backerBadgeIcon: null,
  rating: 1500,
  reputation: 80,
  mode: .classic,
  tc: '3+2',
  stake: '5',
  rec: false,
  wait: 120,
  isOnline: true,
  lastSeen: null,
  mine: false,
  commission: commission,
  position: 1,
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1100, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

/// A row sits where it does because its creator paid, and until now only the
/// order said so: the booster saw a second of glow, everybody else nothing.
void main() {
  final board = t.lobby.board;

  testWidgets(
    'a boosted row is marked Promoted in the table, a plain one not',
    (tester) async {
      await _pump(
        tester,
        LobbyTable(
          rows: [
            _row(id: 'boosted', commission: 5),
            _row(id: 'plain'),
          ],
          now: DateTime(2026, 11, 1, 12),
          flashedId: null,
          onJoin: (_) {},
          onBoost: (_) {},
          boostingId: null,
          onClearFilter: null,
          density: LobbyDensity.of(area: 1100, window: 1440),
        ),
      );

      expect(find.text(board.promoted), findsOneWidget);
    },
  );

  testWidgets('the mark explains itself and names no amount', (tester) async {
    await _pump(
      tester,
      LobbyTable(
        rows: [_row(id: 'boosted', commission: 37)],
        now: DateTime(2026, 11, 1, 12),
        flashedId: null,
        onJoin: (_) {},
        onBoost: (_) {},
        boostingId: null,
        onClearFilter: null,
        density: LobbyDensity.of(area: 1100, window: 1440),
      ),
    );

    expect(find.byTooltip(board.promotedHint), findsOneWidget);
    expect(find.textContaining('37'), findsNothing);
  });

  testWidgets('a boosted card on a phone is marked Promoted too', (
    tester,
  ) async {
    await _pump(
      tester,
      LobbyGameCard(
        game: _row(id: 'boosted', commission: 5),
        now: DateTime(2026, 11, 1, 12),
        onJoin: (_) {},
        onBoost: (_) {},
        boostingId: null,
      ),
    );

    expect(find.text(board.promoted), findsOneWidget);
  });
}
