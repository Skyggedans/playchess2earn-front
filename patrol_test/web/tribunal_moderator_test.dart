// e2e-needs: fairplay moderator
//
// The moderator's own side of a confirmed case, end to end, in the real web
// client (EG-667). The screen has promised a candidate "a share of
// confirmed-case fines" since it shipped and the mockup prints the figure on
// the moderator's card; until the fine existed, the panel that read the
// evidence was paid nothing and the card only said a pool was there.
//
// The reviewer whose fifth vote passed the sentence signs in, reads on their
// own status card what the pool paid them this month, and finds the same money
// in their ledger under a name — not under "Other". The four other seats on
// the case are reviewer names that belong to no account, so the whole fine is
// this one moderator's: the figure on the card and the figure in the ledger are
// the same number, and the seed prints it rather than the test computing it.
//
// The verdict is the back repo's scripts/e2e-fairplay.sh with the role
// `moderator`: the round is played for real in k6 with money enforced, the case
// is written by SQL (only the detector opens engine cases), and e2eMod1's real
// vote over the API passes the sentence — which claws back, refunds the victim,
// and only then fines what is left for the panel.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

void main() {
  patrolTest(
    'the moderator whose vote convicted reads their share of the fine on '
    'their own card and finds it named in their ledger',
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

      await runRealApp($, () async {
        await signInAs($, fairPlayModerator);

        // The shell first: signing in only submits the form, and its own
        // redirect to the lobby overwrites a route asked for before it lands.
        await $(E2eKeys.navTournaments).waitUntilExists();

        logStep('the moderator\'s own status card on the Tribunal tab');
        await openPath($, '/@me/tribunal');

        await waitUntil(
          $,
          () => find.text('You are an active moderator').evaluate().isNotEmpty,
          () => 'the status card never appeared for $fairPlayModeratorNickname',
        );

        logStep('it prints what the fine pool paid them: $fairPlayModFee');
        await waitUntil(
          $,
          () => find
              .textContaining(RegExp('earnings this month'))
              .evaluate()
              .isNotEmpty,
          () => 'the card never named the month\'s earnings',
        );

        final stats = find.textContaining(RegExp('earnings this month'));
        final sentence = $.tester.widget<Text>(stats.first).data ?? '';

        // The same number the ledger holds, formatted as the client prints
        // money in a sentence.
        expect(
          sentence,
          matches(dollars(fairPlayModFee)),
          reason: 'the card says "$sentence", not the $fairPlayModFee paid',
        );
        expect(sentence, isNot(contains('Accuracy 0%')));

        // The Balance tab, which is where the ledger rows are: /@me/wallet is
        // the crypto side (addresses, deposits, withdrawals).
        logStep('and the same money is named in the ledger');
        await openPath($, '/@me/balance');

        await waitUntil(
          $,
          () => find.text('Tribunal review fee').evaluate().isNotEmpty,
          () => 'the review fee is not in the ledger, or reads as "Other"',
        );

        await waitUntil(
          $,
          () => find
              .textContaining(dollars(fairPlayModFee))
              .evaluate()
              .isNotEmpty,
          () => 'the ledger row does not carry the $fairPlayModFee fee',
        );
      });
    },
  );
}
