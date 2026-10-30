// e2e-needs: fairplay victim
//
// The other side of a Tribunal case, end to end, in the real web client
// signed in as white. Black beat white on a $10 board; a panel found it engine
// play, and the verdict paid white back the stake plus the fee. Then black
// appealed and a fresh panel overturned the verdict. White signs in to the
// refund's toast; the game in white's own history carries the refund card —
// how much, when, and a link to the public archive — beside the rail that says
// what happens when cheating is confirmed. The archive marks the case
// "Overturned on appeal", white was told so, and white kept the refund: the
// platform paid black back, not white (EG-571, EG-578).
//
// The verdict and the appeal are the back repo's scripts/e2e-fairplay.sh with
// the role `victim`: the round is played for real in k6 with money enforced,
// the case is written by SQL (only the detector opens engine cases), a real
// moderator's vote passes the sentence, black appeals over the API and four
// more real moderators overturn it.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/viewport.dart';
import '../support/waits.dart';

/// When the refund was paid, as the card prints it: `Oct 14, 12:45`.
final _paidAt = RegExp(r'^[A-Z][a-z]{2} \d{1,2}, \d{2}:\d{2}$');

void main() {
  patrolTest(
    'a refunded opponent sees the refund in their history, the overturned '
    'verdict in the archive and in their notifications, and keeps the money',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireFairPlay();

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        await signInAsWhite($);

        logStep('the refund greets white with its toast');
        await $(t.notifications.fairPlayToast.title).waitUntilExists();

        logStep('the refunded game in white\'s own history');
        await openPath($, '/@me/games');
        await $(E2eKeys.fairPlayRefundArchive).waitUntilExists();
        await waitUntil(
          $,
          () => find
              .textContaining(dollars(fairPlayRefund))
              .evaluate()
              .isNotEmpty,
          () => 'the refund card shows the $fairPlayRefund paid back',
        );
        await waitUntil(
          $,
          () => find.textContaining(_paidAt).evaluate().isNotEmpty,
          () => 'the refund card says when it was paid',
        );
        await $(t.user.profile.games.fairPlayRail.title).waitUntilExists();

        logStep('the archive link opens the Tribunal tab: overturned');
        await tapInView($, $(E2eKeys.fairPlayRefundArchive));
        await $(t.user.profile.tribunal.overturned).waitUntilExists();

        // The record of a consensus now carries the game it was about, with a
        // replay anybody auditing it can open (EG-671).
        logStep('the archived verdict shows the game it was about');
        await waitUntil(
          $,
          () => find.textContaining(fairPlayGameId).evaluate().isNotEmpty,
          () => 'the expanded verdict does not name game $fairPlayGameId',
        );
        await $(E2eKeys.archiveReplay).waitUntilExists();

        // And the mark leads to the appeal that made it, instead of saying a
        // verdict was undone without saying by what (EG-671).
        logStep('the overturned mark opens the appeal that overturned it');
        await tapInView($, $(t.user.profile.tribunal.overturned));
        await waitUntil(
          $,
          () => find.textContaining('#$fairPlayAppealId').evaluate().isNotEmpty,
          () => 'the mark did not open appeal #$fairPlayAppealId',
        );

        logStep('white was told the verdict was overturned');
        await openPath($, '/notifications');
        await $(
          t.notifications.notificationTile.fairPlayVerdictOverturned,
        ).waitUntilExists();
        await waitUntil(
          $,
          () => find
              .textContaining('was overturned on appeal')
              .evaluate()
              .isNotEmpty,
          () => 'the notice names the overturned case',
        );

        logStep('white kept the refund: $fairPlayOpponentAvailable available');
        await waitUntil(
          $,
          () => find
              .textContaining(
                pillFigure(double.parse(fairPlayOpponentAvailable)),
              )
              .evaluate()
              .isNotEmpty,
          () =>
              'the balance pill shows $fairPlayOpponentAvailable, the '
              'refund included',
        );
      });
    },
  );
}
