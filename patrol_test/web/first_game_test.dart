// The first game, end to end: the real web client, signed in as white, joins
// the free public game black posted, plays three moves against black's
// scripted replies, resigns, and is shown the loss.
//
// Black is not in this process. It is e2e/black.js in the back repo, a k6
// script that posts the game, answers e2e4/g1f3/f1c4 with e7e5/b8c6/g8f6 over
// STOMP and waits for the resignation. Both players are ordinary accounts that
// scripts/e2e-accounts.sh registered on a throwaway backend (scripts/e2e-stack.sh);
// patrol_test/README.md has the whole recipe.
import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/real_app.dart';

const _whiteEmail = String.fromEnvironment('E2E_WHITE_EMAIL');
const _password = String.fromEnvironment('E2E_PASSWORD');
const _blackNickname = String.fromEnvironment('E2E_BLACK_NICKNAME');

/// White's three moves, each with the piece placement once black has answered
/// it from its script.
const _opening = [
  (
    from: 'e2',
    to: 'e4',
    afterBlack: 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR',
  ),
  (
    from: 'g1',
    to: 'f3',
    afterBlack: 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R',
  ),
  (
    from: 'f1',
    to: 'c4',
    afterBlack: 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R',
  ),
];

void main() {
  patrolTest(
    'white joins black\'s free game, plays three moves, resigns and sees the loss',
    // The lobby ticks every second and the game clocks every half second, so
    // no page here ever settles: every action waits for its own target
    // instead (see E2eKeys).
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      expect(
        [_whiteEmail, _password, _blackNickname].every((v) => v.isNotEmpty),
        isTrue,
        reason:
            'pass --dart-define E2E_WHITE_EMAIL, E2E_PASSWORD and '
            'E2E_BLACK_NICKNAME (scripts/e2e-accounts.sh prints them)',
      );

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        _step('signed out at /welcome; opening the sign-in page');
        await $(E2eKeys.signInEntry).tap();

        _step('signing in as $_whiteEmail');
        await $(E2eKeys.signInEmail).enterText(_whiteEmail);
        await $(E2eKeys.signInPassword).enterText(_password);
        await $(E2eKeys.signInSubmit).tap();

        _step('waiting for $_blackNickname\'s game in the lobby');

        final join = $(E2eKeys.lobbyJoin(_blackNickname));

        await join.waitUntilExists();
        await $.tester.ensureVisible(join.first);
        await join.tap();

        _step('joined; waiting for the board');
        await $(cg.Chessboard).waitUntilVisible();
        await _waitForPlacement($, _initialPlacement);
        await _waitUntil(
          $,
          () => _board($).controller.interactive,
          () => 'the board to take white\'s moves',
        );

        for (final move in _opening) {
          _step('playing ${move.from}${move.to}');
          await _play($, move.from, move.to);

          _step('waiting for black\'s answer');
          await _waitForPlacement($, move.afterBlack);
        }

        _step('resigning');
        await $(E2eKeys.gameResign).tap();
        await $(E2eKeys.gameResignConfirm).tap();

        await $(E2eKeys.gameResult).waitUntilVisible();
        expect($(E2eKeys.gameResult).$(t.game.result.youLost), findsOneWidget);
        _step('the result says ${t.game.result.youLost}');
      });
    },
  );
}

/// The starting position's piece placement, as a FEN's first field.
const _initialPlacement = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';

void _step(String message) => debugPrint('[e2e] $message');

cg.Chessboard _board(PatrolIntegrationTester $) =>
    $.tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));

String _placement(PatrolIntegrationTester $) =>
    _board($).controller.fen.split(' ').first;

/// Pumps real frames until [condition] holds, or fails after [timeout] with
/// [describe]'s account of what it was waiting for, taken at that moment.
Future<void> _waitUntil(
  PatrolIntegrationTester $,
  bool Function() condition,
  String Function() describe, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final deadline = DateTime.now().add(timeout);

  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('gave up after $timeout waiting for ${describe()}');
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    await $.pump();
  }
}

Future<void> _waitForPlacement(PatrolIntegrationTester $, String placement) {
  return _waitUntil(
    $,
    () => _placement($) == placement,
    () => 'the board to show $placement (it shows ${_placement($)})',
  );
}

/// Plays [from]→[to] by tapping the two squares, the way a player does.
///
/// A tap that lands before the board has taken the game's legal moves is
/// ignored, so the move is tried again until the board changes; whether it
/// changed to the right position is the next wait's business.
Future<void> _play(PatrolIntegrationTester $, String from, String to) async {
  final before = _placement($);

  for (final attempt in Iterable<int>.generate(5, (i) => i + 1)) {
    await $.tester.tapAt(_squareCentre($, from));
    await $.pump();
    await $.tester.tapAt(_squareCentre($, to));
    await $.pump();

    final deadline = DateTime.now().add(const Duration(seconds: 3));

    while (DateTime.now().isBefore(deadline)) {
      if (_placement($) != before) return;

      await Future<void>.delayed(const Duration(milliseconds: 200));
      await $.pump();
    }

    _step('$from$to did not register (attempt $attempt); trying again');
  }

  fail('$from$to never registered; the board still shows $before');
}

/// The centre of [square] ('e2') on the board, from white's side.
Offset _squareCentre(PatrolIntegrationTester $, String square) {
  final board = find.descendant(
    of: find.byType(cg.Chessboard),
    matching: find.byKey(const ValueKey('board-container')),
  );

  final size = _board($).squareSize;
  final topLeft = $.tester.getTopLeft(board);
  final file = square.codeUnitAt(0) - 'a'.codeUnitAt(0);
  final rank = int.parse(square.substring(1)) - 1;

  return topLeft + Offset(file * size + size / 2, (7 - rank) * size + size / 2);
}
