// e2e-needs: profile friends
//
// What a friend's row offers, end to end, in the real web client signed in as
// white. White opens their own Friends tab and finds black there: the row
// names them, and it ends in the two things one actually does with a friend —
// challenge them to a game, and write to them. Both existed and worked in the
// profile header and were never wired into the list the mockup puts them in
// (EG-649); the title beside the nickname and the gate on the Challenge button
// are the fields the wire did not carry until EG-656.
//
// The friendship is the back repo's scripts/e2e-profile.sh with the role
// `friends`: black asks white through the public API and white accepts, so
// this starts with a row to drive rather than a flow to build.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart' show openPath;
import '../support/profile.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/viewport.dart';
import '../support/waits.dart';

void main() {
  patrolTest(
    'a friend\'s row names them and offers a challenge and a message',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireProfile();

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        await signInAsWhite($);

        // The shell first: signing in only submits the form, and its own
        // redirect to the lobby would overwrite a route asked for before it
        // lands — which is exactly what it did the first time this ran.
        await $(E2eKeys.navTournaments).waitUntilExists();

        logStep('opening white\'s own Friends tab');
        await openPath($, '/@me/friends');

        logStep('the seeded friend is in the list');
        await $(profileFriend).waitUntilVisible();

        logStep('the row ends in Challenge and a message button');
        await $(E2eKeys.friendRowChallenge(profileFriend)).waitUntilVisible();
        await $(E2eKeys.friendRowMessage(profileFriend)).waitUntilVisible();

        logStep('Challenge opens the dialog aimed at that friend');
        await $(E2eKeys.friendRowChallenge(profileFriend)).tap();
        await $(
          t.home.cg.challengeTitle(nickname: profileFriend),
        ).waitUntilVisible();

        logStep('and closing it leaves the list as it was');
        await pressEscape($);
        await $(E2eKeys.friendRowChallenge(profileFriend)).waitUntilVisible();

        logStep('the message button opens the thread with them');
        await $(E2eKeys.friendRowMessage(profileFriend)).tap();
        await $(profileFriend).waitUntilVisible();
      });
    },
  );
}
