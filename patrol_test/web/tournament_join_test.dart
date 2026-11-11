// e2e-needs: tournament
//
// Taking a seat in an arena, end to end, in the real web client signed in as
// white. The schedule lists an event white did not create; its page offers the
// one action a signed-in, eligible player has; pressing it seats them, and the
// same button is then the way out. Until this file nothing drove a tournament
// in a browser at all: every arena test was a widget test over a fake, and the
// join that failed on the stand (EG-724) passed all of them.
//
// The arena is the back repo's scripts/e2e-tournament.sh: free, public,
// created by black through the API and two hours out, so it stays scheduled
// for the whole run and nobody is paired.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart' show openPath;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/tournament.dart';
import '../support/waits.dart';

void main() {
  patrolTest(
    'white finds a scheduled arena, takes a seat in it and gives it back',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireTournament();

      final t = AppLocale.en.buildSync().tournaments;

      await runRealApp($, () async {
        await signInAsWhite($);

        // The shell first: signing in only submits the form, and its own
        // redirect to the lobby would overwrite a route asked for before it
        // lands.
        await $(E2eKeys.navTournaments).waitUntilExists();

        logStep('opening the schedule from the header');
        await $(E2eKeys.navTournaments).tap();

        logStep('the seeded arena is on the schedule');
        await $(tournamentName).waitUntilVisible();

        logStep('opening its page');
        await openPath($, '/tournament/$tournamentId');
        await $(tournamentName).waitUntilVisible();

        logStep('joining');
        await $(E2eKeys.tournamentJoin).tap();

        logStep('seated: the action is now the way out');
        await $(E2eKeys.tournamentLeave).waitUntilVisible();
        await $(t.cta.noteFreeToLeave).waitUntilVisible();

        logStep('leaving');
        await $(E2eKeys.tournamentLeave).tap();

        logStep('the seat is free again');
        await $(E2eKeys.tournamentJoin).waitUntilVisible();
      });
    },
  );
}
