// e2e-needs: fairplay panelist
//
// A re-hearing as the reviewer seated on it sees it, in the real web client
// (EG-670). The server has sent both halves since EG-250 and EG-572 and the
// client's model dropped them: a moderator opened an appeal, read the original
// evidence, and voted as if it were a fresh accusation — never seeing the
// statement the appellant was required to write, which is the whole reason an
// appeal is a re-hearing rather than a second look at the same file.
//
// The seed is the back repo's scripts/e2e-fairplay.sh with the role
// `panelist`: the round is played for real in k6 with money enforced, a real
// moderator's vote convicts, the accused files the appeal over the API — and
// nobody votes on it, so its four seats are still open. One of them signs in
// here.
//
// The statement is the sharpest part of the check: the endpoint is public and
// the server sends that field to a seated reviewer only, so reading it in the
// browser proves the gate and the plumbing at once.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/viewport.dart';
import '../support/waits.dart';

void main() {
  patrolTest(
    'a reviewer seated on an appeal is told it is a re-hearing and reads what '
    'the appellant added',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireFairPlay();
      requireFairPlayPanel();

      // The first of e2eMod2..5, the four the appeal is drawn from.
      final panelist = fairPlayPanel.split(',').first;

      await runRealApp($, () async {
        await signInAs($, panelist);

        // The shell first: signing in only submits the form, and its own
        // redirect overwrites a route asked for before it lands.
        await $(E2eKeys.navTournaments).waitUntilExists();

        logStep('the open appeal on the reviewer\'s Tribunal tab');
        await openPath($, '/@me/tribunal');

        await waitUntil(
          $,
          () => find
              .textContaining('Re-hearing of case #$fairPlayCaseId')
              .evaluate()
              .isNotEmpty,
          () =>
              'the appeal of case #$fairPlayCaseId never said it was a '
              're-hearing to $panelist',
        );

        // By key, as everything Patrol drives here is, and through tapInView:
        // the case sits below the fold on a desktop window, and Patrol refuses
        // to press what is not hit-testable.
        logStep('opening the vote box on it');
        await tapInView(
          $,
          $(E2eKeys.tribunalReview(int.parse(fairPlayAppealId))),
        );

        logStep('the statement the appellant filed');
        await waitUntil(
          $,
          () => find.text('What the appellant added').evaluate().isNotEmpty,
          () => 'the vote box carried no statement section',
        );

        // Up to the first comma: a --dart-define value is split on commas
        // somewhere in the web toolchain, so the whole sentence cannot be
        // relied on to arrive intact. The clause that does is still the
        // appellant's own words as the seed wrote them, not a literal here.
        final said = fairPlayStatement.split(',').first.trim();

        await waitUntil(
          $,
          () => find.textContaining(said).evaluate().isNotEmpty,
          () => 'the box does not carry the appellant\'s words ("$said")',
        );
      });
    },
  );
}
