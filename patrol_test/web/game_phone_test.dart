// e2e-needs: black phone
//
// The game screen at a phone's width (EG-565), in the real web client signed
// in as white, every action taken from the phone layout's own controls: the
// recording chip reads Off in its colour — the word gives way at this
// width — the head-to-head opens
// from the opponent's strip above the board, a draw goes out from the "…"
// menu, the resignation from the phase button, and — once the result card is
// closed — the rematch from the info bar's row, which used to be out of reach
// on a phone. Round 2 seats the user at black; the opponent opens and resigns
// after the user's answer.
//
// The opponent is e2e/black.js in the back repo with E2E_SCENARIO=phone.
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

import '../support/board.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/viewport.dart';
import '../support/waits.dart';

/// What the recording chip says: its glyph colour and its tooltip, which is
/// the whole of what it draws once the steady label gives way (EG-683).
({Color? color, String? tooltip}) _recChip(PatrolIntegrationTester $) {
  final chip = find.byKey(E2eKeys.gameRecChip);

  return (
    color: $.tester
        .widget<Icon>(
          find.descendant(
            of: chip,
            matching: find.byIcon(Icons.videocam_outlined),
          ),
        )
        .color,
    tooltip: $.tester
        .widget<Tooltip>(
          find.descendant(of: chip, matching: find.byType(Tooltip)).first,
        )
        .message,
  );
}

const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR';
const _afterE4E5 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR';
const _afterNf3Nc6 = 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R';

void main() {
  patrolTest(
    'plays a game at a phone\'s width from its own controls, rematch included',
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
        // Signed in at the default window: the sign-in page is not what this
        // file is about, and its button sits under the fold of a short one.
        await signInAsWhite($);
        await usePhoneWindow($);
        await joinBlacksGame($);

        // First, before anything else: each side has 30 s for its first move.
        logStep('playing e2e4');
        await playMove($, 'e2', 'e4');
        await waitForPlacement($, _afterE4E5);

        logStep('the recording chip says Off, in its colour at this width');
        // Not the word: below `_steadyLabelMinWidth` plus the screen glyph's
        // room the chip drops its steady label (EG-568), and the phone layout
        // leaves it about 85 px of it. The colour is the statement here and
        // the tooltip is the same in words (EG-683).
        expect(_recChip($), (
          color: Palette.inkFaint,
          tooltip: t.recording.videoPanel.offTitle,
        ));

        logStep('opening the head-to-head from the opponent\'s strip');
        await tapInView(
          $,
          $(E2eKeys.gameSeat(blackNickname)).$(E2eKeys.gameH2h),
        );
        await $(const ValueKey('h2h-total-all')).waitUntilVisible();
        await pressEscape($);

        logStep('playing g1f3');
        await playMove($, 'g1', 'f3');
        await waitForPlacement($, _afterNf3Nc6);

        logStep('offering a draw from the "…" menu');
        await tapInView($, $(E2eKeys.gameMoreMenu));
        await $(E2eKeys.gameOfferDraw).tap();
        await $(E2eKeys.gameOfferDrawConfirm).tap();
        await $(t.game.drawOffer.sentTitle).waitUntilVisible();

        logStep('resigning from the phase button');
        await tapInView($, $(E2eKeys.gameResign));
        await $(E2eKeys.gameResignConfirm).tap();
        await waitForResult($, t.game.result.youLost, score: '0 – 1');

        logStep('closing the card');
        await $(E2eKeys.gameResult).$(t.game.result.analyze).tap();
        await waitForResultToGo($);

        logStep('offering a rematch from the info bar');
        await tapInView($, $(E2eKeys.gameBarRematch));

        logStep('round 2, as black: waiting for white\'s first move');
        await waitForBoard($, placement: _afterE4);

        expect(chessboard($).orientation, dc.Side.black);

        logStep('playing e7e5; the opponent resigns');
        await playMove($, 'e7', 'e5');
        await waitForResult($, t.game.result.youWon, score: '1 – 1');
      });
    },
  );
}
