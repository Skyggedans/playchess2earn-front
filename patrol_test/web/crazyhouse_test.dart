// e2e-needs: black crazyhouse   (tool/e2e_web.sh starts e2e/black.js, the k6 opponent, for this file)
//
// Crazyhouse drops end to end (EG-464): the real web client, signed in as
// white, joins black's free crazyhouse game, takes a pawn, drags it from its
// hand onto the board, and sees black's own drop land — the pawn each side
// took back on the board, both hands empty — before black resigns.
//
// Black is e2e/black.js's `crazyhouse` scenario in the back repo: it answers
// e2e4/e4d5 with d7d5/d8d5 over STOMP, checks that white's drop is framed the
// way scalachess writes it, drops its own pawn on e4 and resigns.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

import '../support/board.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

void main() {
  patrolTest(
    'white drops a pawn from the hand, sees black drop one back and wins',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        await signInAsWhite($);
        await joinBlacksGame($);

        logStep('playing e2e4');
        await playMove($, 'e2', 'e4');
        await waitForPlacement(
          $,
          'rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR',
        );

        logStep('taking on d5; black takes back with the queen');
        await playMove($, 'e4', 'd5');
        await waitForPlacement(
          $,
          'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR',
        );
        await waitForHand($, 'white', 'pawn', 1);
        await waitForHand($, 'black', 'pawn', 1);

        logStep('dragging the pawn from the hand onto e3');
        await playDrop($, 'pawn', 'e3');
        await waitForHand($, 'white', 'pawn', 0);

        logStep('waiting for black\'s drop on e4');
        await waitForPlacement(
          $,
          'rnb1kbnr/ppp1pppp/8/3q4/4p3/4P3/PPPP1PPP/RNBQKBNR',
        );
        await waitForHand($, 'black', 'pawn', 0);

        await waitForResult($, t.game.result.youWon);
      });
    },
  );
}
