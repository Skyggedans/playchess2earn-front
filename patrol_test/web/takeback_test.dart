// e2e-needs: black takeback
//
// The takeback and a resignation over a standing offer, end to end, in the
// real web client signed in as white: after 1.e4 e5 white plays 2.Nf3, asks
// for it back and black grants it — the board is back after e5, white is to
// move, and the abort is not on offer (both sides have moved); white plays
// 2.d4 instead and black answers. White then offers a draw, and while the
// offer stands resigns over it. The client's rules this drives are
// GR-FRAME-11 (the takeback frame takes exactly the last ply off the board),
// GR-INTER-15 (no abort once both have moved) and GR-INTER-14 (the flag stays
// offered while an offer stands, and the server takes the resignation).
//
// Black is e2e/black.js in the back repo with E2E_SCENARIO=takeback: it
// answers e2e4, leaves g1f3 unanswered, grants the takeback, answers d2d4,
// leaves the draw offer standing and expects the resignation.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/board.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

const _afterE4E5 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR';
const _afterNf3 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R';
const _afterD4D5 = 'rnbqkbnr/ppp2ppp/8/3pp3/3PP3/8/PPP2PPP/RNBQKBNR';

void main() {
  patrolTest(
    'white takes a move back, plays another, offers a draw and resigns over it',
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
        await waitForPlacement($, _afterE4E5);

        logStep('playing g1f3, which black leaves unanswered');
        await playMove($, 'g1', 'f3');
        await waitForPlacement($, _afterNf3);

        logStep('asking for the move back');
        await $(E2eKeys.gameTakeback).tap();
        await $(E2eKeys.gameTakebackConfirm).tap();

        logStep('waiting for black to grant it');
        await waitForBoard($, placement: _afterE4E5);
        expect(
          $(E2eKeys.gameAbort).exists,
          isFalse,
          reason: 'both sides have moved: no abort after a takeback',
        );

        logStep('playing d2d4 instead');
        await playMove($, 'd2', 'd4');
        await waitForPlacement($, _afterD4D5);

        logStep('offering a draw');
        await $(E2eKeys.gameOfferDraw).tap();
        await $(t.game.drawOffer.sentTitle).waitUntilVisible();

        logStep('resigning over the standing offer');
        await resign($);
        await waitForResult($, t.game.result.youLost, score: '0 – 1');
      });
    },
  );
}
