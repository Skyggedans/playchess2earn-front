// e2e-needs: profile friends
//
// Blocking a player, end to end, in the real web client signed in as white,
// against a real second account. White opens black's profile — the two are
// friends — blocks them from the menu after being asked, and the profile then
// says so and offers no way to reach them; the friendship went with the block.
// Unblocking brings the buttons back, with the two as strangers. Until this
// file the block was driven only by widget tests over a fake repository
// (EG-734).
//
// The friendship is the back repo's scripts/e2e-profile.sh with the role
// `friends`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart' show openPath;
import '../support/profile.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

void main() {
  patrolTest(
    'white blocks a friend from their profile, and unblocks them again',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireProfile();

      final t = AppLocale.en.buildSync().user.profile;

      await runRealApp($, () async {
        await signInAsWhite($);

        // The shell first: signing in only submits the form, and its own
        // redirect to the lobby would overwrite a route asked for before it
        // lands.
        await $(E2eKeys.navTournaments).waitUntilExists();

        logStep('opening $profileFriend\'s profile: a friend');
        await openPath($, '/@$profileFriend');
        await $(t.actions.areFriends).waitUntilVisible();

        logStep('blocking them from the menu');
        await $(PopupMenuButton<String>).tap();
        await $(t.actions.block).tap();

        logStep('asked first, with what a block does');
        await $(t.block.title(nickname: profileFriend)).waitUntilVisible();
        await $(t.block.confirm).last.tap();

        logStep('blocked: said so, and no way to reach them');
        await $(t.actions.blocked).waitUntilVisible();
        expect($(t.actions.challenge), findsNothing);
        expect($(t.actions.areFriends), findsNothing);

        logStep('unblocking from the same menu');
        await $(PopupMenuButton<String>).tap();
        await $(t.actions.unblock).tap();

        logStep('strangers again: the friendship went with the block');
        await $(t.actions.addFriend).waitUntilVisible();
        expect($(t.actions.blocked), findsNothing);
      });
    },
  );
}
