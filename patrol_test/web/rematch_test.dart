// e2e-needs: black rematch
//
// The rematch, end to end: three rounds on one board, in the real web client
// signed in as the player who sits white in round 1. Round 1 is the first
// game (three moves, the user resigns); the user then offers a rematch from
// the result card and the opponent accepts. Every rematch swaps the colours
// (EG-501): in round 2 the user has black, the board turns, and the opponent,
// white now, opens; the user answers twice and the opponent resigns. The
// opponent offers the next rematch, the user accepts it from the card, and
// round 3, white again, ends with the user resigning. The card puts the
// user's own wins first: 0 – 1, 1 – 1, 1 – 2. Every new round starts on a
// fresh board that takes moves — which is what the September rematch
// incidents were about: a card or a board that kept something of the last
// round.
//
// The opponent is e2e/black.js in the back repo with E2E_SCENARIO=rematch: it
// answers the user's moves, accepts the first rematch, opens round 2 as white
// and resigns it, offers the second rematch and checks every frame of the way.
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/board.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR';
const _afterE4E5 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR';
const _afterE5Nf3 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R';
const _afterNf3Nc6 = 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R';
const _afterBc4Nf6 = 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R';

/// White's move and the placement once black has answered it from its script.
typedef _Exchange = ({String from, String to, String afterBlack});

const _round1 = <_Exchange>[
  (from: 'e2', to: 'e4', afterBlack: _afterE4E5),
  (from: 'g1', to: 'f3', afterBlack: _afterNf3Nc6),
  (from: 'f1', to: 'c4', afterBlack: _afterBc4Nf6),
];

/// Black's move and the placement once white has answered it; none when
/// white resigns instead.
typedef _Answer = ({String from, String to, String? afterWhite});

/// Round 2, the user black: the opponent opens 1.e4, and resigns after 2...Nc6.
const _round2 = <_Answer>[
  (from: 'e7', to: 'e5', afterWhite: _afterE5Nf3),
  (from: 'b8', to: 'c6', afterWhite: null),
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

Future<void> _answer(PatrolIntegrationTester $, List<_Answer> answers) async {
  for (final answer in answers) {
    logStep('playing ${answer.from}${answer.to}');
    await playMove($, answer.from, answer.to);

    final afterWhite = answer.afterWhite;

    if (afterWhite != null) {
      logStep('waiting for white\'s answer');
      await waitForPlacement($, afterWhite);
    }
  }
}

void main() {
  patrolTest(
    'loses as white, offers a rematch, wins round 2 as black, accepts a rematch and loses round 3 as white',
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

        logStep('waiting for the opponent to accept and round 2 to open');
        await waitForResultToGo($);

        // The colours swapped: the opponent, white now, opens with 1.e4.
        logStep('round 2, as black: waiting for white\'s first move');
        await waitForBoard($, placement: _afterE4);

        expect(chessboard($).orientation, dc.Side.black);

        await _answer($, _round2);

        logStep('waiting for the opponent to resign');
        await waitForResult($, t.game.result.youWon, score: '1 – 1');

        logStep('waiting for the opponent\'s rematch offer');
        await $(E2eKeys.gameResult).$(t.game.rematchOffered).waitUntilVisible();

        logStep('accepting it from the card');
        await $(E2eKeys.gameRematch).tap();
        await waitForResultToGo($);
        await waitForBoard($);

        // The colours swapped back: the user opens.
        logStep('round 3, as white');
        await _play($, _round3);
        await resign($);
        await waitForResult($, t.game.result.youLost, score: '1 – 2');
      });
    },
  );
}
