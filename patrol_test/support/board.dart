import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'waits.dart';

/// The starting position's piece placement, as a FEN's first field.
const initialPlacement = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';

/// The game page's interactive board. Static boards (previews, the live block
/// on the home page) are a different widget and never match.
cg.Chessboard chessboard(PatrolIntegrationTester $) =>
    $.tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));

/// What the board shows: the piece placement, a FEN's first field.
String boardPlacement(PatrolIntegrationTester $) =>
    chessboard($).controller.fen.split(' ').first;

/// Waits until the game page's board is on screen, shows [placement] (the
/// start position by default) and takes the viewer's moves.
Future<void> waitForBoard(
  PatrolIntegrationTester $, {
  String placement = initialPlacement,
}) async {
  await $(cg.Chessboard).waitUntilVisible();
  await waitForPlacement($, placement);
  await waitUntil(
    $,
    () => chessboard($).controller.interactive,
    () => 'the board to take moves',
  );
}

/// Waits until the board shows [placement] — after a move of the opponent's,
/// say — and fails naming what it shows instead.
Future<void> waitForPlacement(PatrolIntegrationTester $, String placement) {
  return waitUntil(
    $,
    () => boardPlacement($) == placement,
    () => 'the board to show $placement (it shows ${boardPlacement($)})',
  );
}

/// Plays [from]→[to] ('e2', 'e4') by tapping the two squares, the way a player
/// does.
///
/// A tap that lands before the board has taken the game's legal moves is
/// ignored, so the move is tried again until the board changes; whether it
/// changed to the right position is the next wait's business
/// ([waitForPlacement]).
Future<void> playMove(PatrolIntegrationTester $, String from, String to) async {
  final before = boardPlacement($);

  for (final attempt in Iterable<int>.generate(5, (i) => i + 1)) {
    await $.tester.tapAt(squareCentre($, from));
    await $.pump();
    await $.tester.tapAt(squareCentre($, to));
    await $.pump();

    final deadline = DateTime.now().add(const Duration(seconds: 3));

    while (DateTime.now().isBefore(deadline)) {
      if (boardPlacement($) != before) return;

      await Future<void>.delayed(const Duration(milliseconds: 200));
      await $.pump();
    }

    logStep('$from$to did not register (attempt $attempt); trying again');
  }

  fail('$from$to never registered; the board still shows $before');
}

/// The centre of [square] ('e2') on screen, from whichever side the board is
/// turned to — white's at the bottom for white, black's for black.
Offset squareCentre(PatrolIntegrationTester $, String square) {
  final container = find.descendant(
    of: find.byType(cg.Chessboard),
    matching: find.byKey(const ValueKey('board-container')),
  );

  final board = chessboard($);
  final size = board.squareSize;
  final topLeft = $.tester.getTopLeft(container);
  final file = square.codeUnitAt(0) - 'a'.codeUnitAt(0);
  final rank = int.parse(square.substring(1)) - 1;
  final isBlackBelow = board.orientation == .black;
  final column = isBlackBelow ? 7 - file : file;
  final row = isBlackBelow ? rank : 7 - rank;

  return topLeft + Offset(column * size + size / 2, row * size + size / 2);
}
