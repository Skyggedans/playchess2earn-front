import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/board_block.dart';

import 'waits.dart';

/// The starting position's piece placement, as a FEN's first field.
const initialPlacement = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';

/// The game page's interactive board. Static boards (previews, the live block
/// on the home page) are a different widget and never match.
cg.Chessboard chessboard(PatrolIntegrationTester $) =>
    $.tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));

/// What the board shows: the piece placement, a FEN's first field — without
/// a crazyhouse board's hands, which the board's FEN carries in brackets and
/// the hands beside it show ([handCount]).
///
/// Read off the post-game board once the game is over (EG-560). The live board
/// shows a move only when the server's frame for it arrives, and an opponent
/// who resigns the instant a move lands sends the game-over frame right behind
/// it: the page swaps the live board for the post-game one before a poll can
/// see the move there. The post-game board shows the final position, so a move
/// that ended the game still reads as played.
String boardPlacement(PatrolIntegrationTester $) {
  final live = find.byType(cg.Chessboard);
  final fen = live.evaluate().isNotEmpty
      ? $.tester.widget<cg.Chessboard>(live).controller.fen
      : $.tester
            .widget<cg.StaticChessboard>(
              find.descendant(
                of: find.byType(BoardBlock),
                matching: find.byType(cg.StaticChessboard),
              ),
            )
            .fen;

  return fen.split(' ').first.replaceAll(RegExp(r'\[[^\]]*\]'), '');
}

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

/// What [side]'s crazyhouse hand shows for [role] ('white', 'pawn'): the
/// count on its slot, or 0 while the hand holds none of it.
int handCount(PatrolIntegrationTester $, String side, String role) {
  final count = find.descendant(
    of: find.byKey(E2eKeys.pocketCount(side, role)),
    matching: find.byType(Text),
  );

  return count.evaluate().isEmpty
      ? 0
      : int.parse($.tester.widget<Text>(count.first).data!);
}

/// Waits until [side]'s hand shows [count] of [role], and fails naming what
/// it shows instead.
Future<void> waitForHand(
  PatrolIntegrationTester $,
  String side,
  String role,
  int count,
) => waitUntil(
  $,
  () => handCount($, side, role) == count,
  () =>
      '$side\'s hand to hold $count $role (it holds ${handCount($, side, role)})',
);

/// Drops the [role] ('pawn') of white's hand on [square] ('e3') the way a
/// player does: dragging it from the hand onto the board.
///
/// A drag that lands before the board has taken the position's drops is
/// ignored, so the drop is tried again until the board changes, as
/// [playMove] does.
Future<void> playDrop(
  PatrolIntegrationTester $,
  String role,
  String square,
) async {
  final before = boardPlacement($);
  final slot = find.byKey(E2eKeys.pocketSlot('white', role));

  // The player's hand is under the board, and a desktop page is taller than
  // the test's window: a drag that starts off screen touches nothing.
  await $.tester.ensureVisible(slot);
  await $.pump();

  for (final attempt in Iterable<int>.generate(5, (i) => i + 1)) {
    final from = $.tester.getCenter(slot);
    final to = squareCentre($, square);
    final gesture = await $.tester.startGesture(from);

    await $.pump();

    for (final step in Iterable<int>.generate(4, (i) => i + 1)) {
      await gesture.moveTo(Offset.lerp(from, to, step / 4)!);
      await $.pump();
    }

    await gesture.up();
    await $.pump();

    final deadline = DateTime.now().add(const Duration(seconds: 3));

    while (DateTime.now().isBefore(deadline)) {
      if (boardPlacement($) != before) return;

      await Future<void>.delayed(const Duration(milliseconds: 200));
      await $.pump();
    }

    logStep('the drop $role@$square did not register (attempt $attempt)');
  }

  fail(
    'the drop $role@$square never registered; the board still shows $before',
  );
}
