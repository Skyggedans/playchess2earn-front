import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';

import '../../support/pump_at.dart';

final _now = DateTime.utc(2026, 8, 23, 12);

Future<void> _pump(
  WidgetTester tester, {
  required bool isOnline,
  DateTime? lastSeen,
}) => pumpAtWidth(
  tester,
  400,
  PresenceLabel(isOnline: isOnline, lastSeen: lastSeen, now: _now),
);

void main() {
  final board = t.lobby.board;

  testWidgets('a player at the board is simply online', (tester) async {
    await _pump(
      tester,
      isOnline: true,
      lastSeen: _now.subtract(const Duration(minutes: 20)),
    );

    // Even with a stamp in hand: it would be the start of their session.
    expect(find.text(board.online), findsOneWidget);
  });

  testWidgets('an away player is dated', (tester) async {
    await _pump(
      tester,
      isOnline: false,
      lastSeen: _now.subtract(const Duration(minutes: 12)),
    );

    expect(find.text(board.lastSeen(ago: '12m 00s')), findsOneWidget);
  });

  testWidgets('hours read as hours', (tester) async {
    await _pump(
      tester,
      isOnline: false,
      lastSeen: _now.subtract(const Duration(hours: 3, minutes: 5)),
    );

    expect(find.text(board.lastSeen(ago: '3h 05m')), findsOneWidget);
  });

  testWidgets('with no stamp it falls back to what the row always said', (
    tester,
  ) async {
    // An older frame, or an account that has never connected. "Offline" is
    // still true; an invented duration would not be.
    await _pump(tester, isOnline: false);

    expect(find.text(board.offline), findsOneWidget);
  });
}
