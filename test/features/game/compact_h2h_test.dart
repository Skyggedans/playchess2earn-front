import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/head_to_head.dart';

import 'support/game_page_harness.dart';

/// White a queen up.
const _whiteAhead = 'rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

final _record = headToHeadProvider(harnessGameId).overrideWith(
  (ref) async => HeadToHead(
    whiteNickname: harnessWhite.nickname,
    blackNickname: harnessBlack.nickname,
    whiteScore: 1,
    blackScore: 2,
    boards: 3,
  ),
);

Finder _inSeat(String nickname, Finder matching) => find.descendant(
  of: find.byKey(E2eKeys.gameSeat(nickname)),
  matching: matching,
);

void main() {
  testWidgets('a phone reaches the head-to-head from the opponent\'s strip', (
    tester,
  ) async {
    // Both chips sat behind a gate that a phone never passes.
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false),
      overrides: [_record],
    );

    expect(
      _inSeat(harnessBlack.nickname, find.byKey(E2eKeys.gameH2h)),
      findsOneWidget,
    );

    await tester.tap(find.byKey(E2eKeys.gameH2h));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('h2h-total-all')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the narrowest phone fits the chip and its panel', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: 320,
      state: harnessGame(isRecordable: false),
      overrides: [_record],
    );

    await tester.tap(find.byKey(E2eKeys.gameH2h));
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
  });

  testWidgets('the chip is there while the table is still open', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false, status: .waitingForOpponent),
      overrides: [_record],
    );

    expect(find.byKey(E2eKeys.gameH2h), findsOneWidget);
  });

  testWidgets('a phone shows the material lead beside the side that has it', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false, fen: _whiteAhead),
    );

    expect(_inSeat(harnessWhite.nickname, find.text('+9')), findsOneWidget);
    expect(_inSeat(harnessBlack.nickname, find.text('+9')), findsNothing);
  });

  testWidgets('a tablet shows the lead on the leader\'s half of the bar', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: harnessGame(isRecordable: false, fen: _whiteAhead),
      overrides: [stackedLayout],
    );

    final lead = tester.getCenter(find.text('+9'));
    final white = tester.getCenter(
      find.byKey(E2eKeys.gameSeat(harnessWhite.nickname)),
    );
    final black = tester.getCenter(
      find.byKey(E2eKeys.gameSeat(harnessBlack.nickname)),
    );

    expect((lead.dx - white.dx).abs(), lessThan((lead.dx - black.dx).abs()));
  });

  testWidgets('crazyhouse shows no lead', (tester) async {
    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: harnessGame(
        isRecordable: false,
        variant: .crazyHouse,
        fen: _whiteAhead,
      ),
    );

    expect(find.text('+9'), findsNothing);
  });
}
