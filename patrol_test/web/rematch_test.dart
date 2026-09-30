// e2e-needs: black rematch
//
// The rematch, end to end: three rounds on one board, in the real web client
// signed in as white. Round 1 is the first game (three moves, white resigns);
// white then offers a rematch from the result card and black accepts, round 2
// is played and black resigns, black offers the rematch and white accepts it
// from the card, and round 3 ends with white resigning again. The score runs
// 0 – 1, 1 – 1, 1 – 2 on the card, and every new round starts on a fresh
// board that takes moves — which is what the September rematch incidents
// were about: a card or a board that kept something of the last round.
//
// Black is e2e/black.js in the back repo with E2E_SCENARIO=rematch: it
// answers white's moves, accepts the first rematch, resigns round 2, offers
// the second rematch and checks every frame of the way.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/board.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

const _afterE4E5 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR';
const _afterNf3Nc6 = 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R';
const _afterBc4Nf6 = 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R';

/// White's move and the placement once black has answered it from its script.
typedef _Exchange = ({String from, String to, String afterBlack});

const _round1 = <_Exchange>[
  (from: 'e2', to: 'e4', afterBlack: _afterE4E5),
  (from: 'g1', to: 'f3', afterBlack: _afterNf3Nc6),
  (from: 'f1', to: 'c4', afterBlack: _afterBc4Nf6),
];

const _round2 = <_Exchange>[
  (from: 'e2', to: 'e4', afterBlack: _afterE4E5),
  (from: 'g1', to: 'f3', afterBlack: _afterNf3Nc6),
];

const _round3 = <_Exchange>[(from: 'e2', to: 'e4', afterBlack: _afterE4E5)];

Future<void> _play(PatrolIntegrationTester $, List<_Exchange> moves) async {
  for (final move in moves) {
    logStep('playing ${move.from}${move.to}');
    await playMove($, move.from, move.to);

    logStep('waiting for black\'s answer');
    await waitForPlacement($, move.afterBlack);
  }
}

void main() {
  patrolTest(
    'white loses, offers a rematch, wins round 2, accepts a rematch and loses round 3',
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

        logStep('round 1');
        await _play($, _round1);
        await resign($);
        await waitForResult($, t.game.result.youLost, score: '0 – 1');

        logStep('offering a rematch from the card');
        await $(E2eKeys.gameRematch).tap();

        logStep('waiting for black to accept and round 2 to open');
        await waitForResultToGo($);
        await waitForBoard($);

        logStep('round 2');
        await _play($, _round2);

        logStep('waiting for black to resign');
        await waitForResult($, t.game.result.youWon, score: '1 – 1');

        logStep('waiting for black\'s rematch offer');
        await $(E2eKeys.gameResult).$(t.game.rematchOffered).waitUntilVisible();

        logStep('accepting it from the card');
        await $(E2eKeys.gameRematch).tap();
        await waitForResultToGo($);
        await waitForBoard($);

        logStep('round 3');
        await _play($, _round3);
        await resign($);
        await waitForResult($, t.game.result.youLost, score: '1 – 2');
      });
    },
  );
}
