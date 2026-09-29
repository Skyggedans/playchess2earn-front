// e2e-needs: black   (tool/e2e_web.sh starts e2e/black.js, the k6 opponent, for this file)
//
// The first game, end to end: the real web client, signed in as white, joins
// the free public game black posted, plays three moves against black's
// scripted replies, resigns, and is shown the loss.
//
// Black is not in this process. It is e2e/black.js in the back repo, a k6
// script that posts the game, answers e2e4/g1f3/f1c4 with e7e5/b8c6/g8f6 over
// STOMP and waits for the resignation. Both players are ordinary accounts that
// scripts/e2e-accounts.sh registered on a throwaway backend (scripts/e2e-stack.sh);
// patrol_test/README.md has the whole recipe.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/board.dart';
import '../support/real_app.dart';
import '../support/waits.dart';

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
        logStep('signed out at /welcome; opening the sign-in page');
        await $(E2eKeys.signInEntry).tap();

        logStep('signing in as $_whiteEmail');
        await $(E2eKeys.signInEmail).enterText(_whiteEmail);
        await $(E2eKeys.signInPassword).enterText(_password);
        await $(E2eKeys.signInSubmit).tap();

        logStep('waiting for $_blackNickname\'s game in the lobby');

        final join = $(E2eKeys.lobbyJoin(_blackNickname));

        await join.waitUntilExists();
        await $.tester.ensureVisible(join.first);
        await join.tap();

        logStep('joined; waiting for the board');
        await waitForBoard($);

        for (final move in _opening) {
          logStep('playing ${move.from}${move.to}');
          await playMove($, move.from, move.to);

          logStep('waiting for black\'s answer');
          await waitForPlacement($, move.afterBlack);
        }

        logStep('resigning');
        await $(E2eKeys.gameResign).tap();
        await $(E2eKeys.gameResignConfirm).tap();

        await $(E2eKeys.gameResult).waitUntilVisible();
        expect($(E2eKeys.gameResult).$(t.game.result.youLost), findsOneWidget);
        logStep('the result says ${t.game.result.youLost}');
      });
    },
  );
}
