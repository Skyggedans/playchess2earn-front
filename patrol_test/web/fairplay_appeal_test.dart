// e2e-needs: fairplay accused
//
// A convicted player's way through the Tribunal, end to end, in the real web
// client signed in as white. White won a $10 board, a panel found it engine
// play, and the verdict locked the account and took the stake plus the fee
// back for the opponent. Signing in lands on the lockout, not the lobby: the
// case's game as a row with a replay, and the money as it stands — what is
// still white's to withdraw, and what the case took. The withdrawal opens
// over the lockout and the replay opens the game, because a lock keeps a
// player out of play, not out of their money or their history (EG-574). The
// appeal names the verdict it contests, sends a statement, and the review
// reads that statement back from the server. A fresh panel of four overturns
// the verdict; the decision says the money is back, and "Back to the lobby"
// leaves a player who is no longer locked in the lobby with it in the balance
// (EG-571, EG-576, EG-577).
//
// The verdict is the back repo's scripts/e2e-fairplay.sh with the role
// `accused`: the round is played for real in k6 with money enforced, the case
// is written by SQL (only the detector opens engine cases), and a real
// moderator's vote passes the sentence. The fresh panel are the four other
// moderators it registers; the test casts their votes over HTTP.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/integration/pages.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

import '../support/fairplay.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/viewport.dart';
import '../support/waits.dart';

const _statement =
    'These were my opening preparation lines, played from memory. I can show '
    'the prep files and the dates I wrote them.';

void main() {
  patrolTest(
    'a convicted player sees the case and the money on the lockout, appeals, '
    'and walks back into the lobby once a fresh panel overturns the verdict',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireFairPlay();
      requireFairPlayModerator();

      final t = AppLocale.en.buildSync();
      final available = dollars(fairPlayAccusedAvailable);
      final taken = dollars(fairPlayClawback);
      // An overturn gives back the clawback AND the fine the verdict took for
      // the panel (EG-667, ModeratorFeeService.returnFine); the panel's fees
      // stay paid. This expected the clawback alone, from before the fine
      // existed, and read the returned fine as 2.00 too many (EG-690).
      final restored = pillFigure(
        double.parse(fairPlayAccusedAvailable) +
            double.parse(fairPlayClawback) +
            double.parse(fairPlayFine),
      );

      await runRealApp($, () async {
        await signInAsWhite($);

        logStep('signed in under a lock: the lockout, not the lobby');
        await $(E2eKeys.lockout).waitUntilExists();

        logStep(
          'the case\'s game is a row: vs $fairPlayOpponent, a \$10 stake',
        );
        await waitUntil(
          $,
          () =>
              find.textContaining('vs $fairPlayOpponent').evaluate().isNotEmpty,
          () => 'the lockout names the opponent of game #$fairPlayGameId',
        );
        await waitUntil(
          $,
          () => find
              .textContaining(RegExp('stake ${dollars('10').pattern}'))
              .evaluate()
              .isNotEmpty,
          () => 'the case\'s row shows the \$10.00 stake',
        );
        expect($(E2eKeys.lockoutReplay).exists, isTrue, reason: 'Replay →');

        logStep(
          'the money: $fairPlayAccusedAvailable to withdraw, '
          '$fairPlayClawback taken for the case',
        );
        await $(t.user.lockout.money.takenLabel).waitUntilExists();
        await waitUntil(
          $,
          () => find.textContaining(taken).evaluate().isNotEmpty,
          () => 'the money card shows the $fairPlayClawback the verdict took',
        );
        await waitUntil(
          $,
          () => find
              .textContaining(RegExp('Withdraw ${available.pattern}'))
              .evaluate()
              .isNotEmpty,
          () =>
              'the withdrawal offers the $fairPlayAccusedAvailable still '
              'available',
        );

        logStep('the withdrawal opens over the lockout');
        await tapInView($, $(E2eKeys.lockoutWithdraw));
        await $(WalletWithdrawDialog).waitUntilExists();
        expect(
          $(E2eKeys.lockout).exists,
          isTrue,
          reason: 'the lockout stays under the withdrawal dialog',
        );
        // The dialog was landed on directly, so its close goes to `/` —
        // which under a lock is the lockout again.
        await $(
          find.descendant(
            of: find.byType(WalletWithdrawDialog),
            matching: find.byIcon(Icons.close),
          ),
        ).tap();
        await waitUntil(
          $,
          () => find.byType(WalletWithdrawDialog).evaluate().isEmpty,
          () => 'the withdrawal dialog closes',
        );
        await $(E2eKeys.lockout).waitUntilExists();

        logStep('Replay opens game #$fairPlayGameId');
        await tapInView($, $(E2eKeys.lockoutReplay));
        await $(GamePage).waitUntilExists();
        await openPath($, '/');
        await $(E2eKeys.lockout).waitUntilExists();

        logStep('the appeal form names the verdict it contests');
        await tapInView($, $(E2eKeys.appealEntry));
        await $(E2eKeys.appealStatement).waitUntilExists();
        await waitUntil(
          $,
          () => find.textContaining('5 of 5').evaluate().isNotEmpty,
          () => 'the form\'s chip carries the original panel\'s 5 of 5',
        );

        logStep('filing the appeal');
        await $(E2eKeys.appealStatement).enterText(_statement);
        await tapInView($, $(E2eKeys.appealConfirm));
        await tapInView($, $(E2eKeys.appealSubmit));

        logStep('the review reads the statement back from the server');
        await $(t.user.lockout.appeal.review.sentTitle).waitUntilExists();
        await waitUntil(
          $,
          () => find
              .textContaining('opening preparation lines')
              .evaluate()
              .isNotEmpty,
          () => 'the review shows the statement that was sent',
        );
        await $(t.user.lockout.appeal.review.outcomesTitle).waitUntilExists();
        await $(t.user.lockout.appeal.review.moneyTitle).waitUntilExists();

        logStep('the fresh panel votes: four times not guilty');
        await panelVotes(await filedAppealId(), 'NOT_GUILTY');

        // No reload: the decision is announced live, and the page that was
        // showing the review turns into the decision (EG-580).

        logStep('the decision: overturned, the money back');
        await $(t.user.lockout.appeal.upheld.title).waitUntilExists();
        await $(
          t.user.lockout.appeal.panel.upheldChip(agree: 4, total: 4),
        ).waitUntilExists();
        await $(t.user.lockout.appeal.upheld.unlocked).waitUntilExists();
        await waitUntil(
          $,
          () => find
              .textContaining(
                RegExp('${taken.pattern} is back in your balance'),
              )
              .evaluate()
              .isNotEmpty,
          () => 'the decision says the $fairPlayClawback came back',
        );

        logStep('back to the lobby, no longer locked');
        await tapInView($, $(E2eKeys.appealBackToLobby));
        await $(E2eKeys.navTournaments).waitUntilExists();
        expect(
          $(E2eKeys.lockout).exists,
          isFalse,
          reason: 'the lock was lifted, so the lockout is gone',
        );
        await waitUntil(
          $,
          () => find.textContaining(restored).evaluate().isNotEmpty,
          () =>
              'the balance pill shows $fairPlayAccusedAvailable plus the '
              '$fairPlayClawback and the $fairPlayFine fine returned',
        );
      });
    },
  );
}
