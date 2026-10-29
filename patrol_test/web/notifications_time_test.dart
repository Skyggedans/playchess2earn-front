// e2e-needs: profile notifications
//
// What a notification row says about when it arrived, end to end, in the real
// web client signed in as white. The centre groups rows into Today and
// Earlier, and until EG-648 every row printed a time of day whatever its age —
// so a three-day-old row under "Earlier" read as "14:05", an hour of a day the
// reader was never told. Here white has one of each: a friend request that
// arrived moments ago, and one the seed dated three days back.
//
// The inbox is the back repo's scripts/e2e-profile.sh with the role
// `notifications`: black asks white to be friends and white accepts, which
// leaves a notification on each side, and then the oldest of white's is dated
// three days back with one UPDATE — the one thing the API cannot be asked for,
// since the server stamps a notification when it writes it.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

import '../support/fairplay.dart' show openPath;
import '../support/profile.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

void main() {
  patrolTest(
    'the notification centre groups Today and Earlier, and an old row says '
    'how many days rather than an hour of no particular day',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireProfile(isAged: true);

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        await signInAsWhite($);

        logStep('opening the notification centre');
        await openPath($, '/notifications');

        logStep('both groups are there: one row is minutes old, one is days');
        await $(t.notifications.groups.today.toUpperCase()).waitUntilVisible();
        await $(
          t.notifications.groups.earlier.toUpperCase(),
        ).waitUntilVisible();

        logStep('the aged row says how many days ago it arrived');
        await $(
          t.notifications.time.days(days: int.parse(profileAgedDays)),
        ).waitUntilVisible();
      });
    },
  );
}
