// e2e-needs: signup
//
// A new account, end to end, in the real web client: a visitor fills in the
// sign-up form and is in — signed in with what they typed and taken on to the
// first-steps page, with no e-mail link in between. That is how the stand is
// set while it is tested by hand (EG-726), and the path nothing in a browser
// had ever walked: the two players every other file signs in as are made by a
// script.
//
// `signup` boots the backend with EMAIL_CONFIRMATION_REQUIRED=false. The
// account is new on every run: the stack's database is thrown away with it.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart' show openPath;
import '../support/finders.dart' show waitGone;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

/// A newcomer no script registered. The password is the players' own, which
/// the stack's rules already accept.
const _email = 'e2e-newcomer@ci.invalid';
const _nickname = 'e2e_newcomer';

void main() {
  patrolTest(
    'a visitor signs up and is in, with no e-mail link to follow',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();

      await runRealApp($, () async {
        logStep('signed out in the lobby; opening the sign-up page');
        await $(E2eKeys.signInEntry).waitUntilExists();
        await openPath($, '/signup');

        logStep('filling the form in as $_email');
        await $(E2eKeys.signUpEmail).enterText(_email);
        await $(E2eKeys.signUpNickname).enterText(_nickname);
        await $(E2eKeys.signUpPassword).enterText(password);
        await $(E2eKeys.signUpConfirmPassword).enterText(password);

        // The boxes and the button are under the fold of the form, and a tap
        // waits for its target to be visible without scrolling to it.
        for (final consent in [
          E2eKeys.signUpAgreeTerms,
          E2eKeys.signUpConfirmAdult,
        ]) {
          await $.tester.ensureVisible(find.byKey(consent));
          await $(consent).tap();
        }

        logStep('creating the account');
        await $.tester.ensureVisible(find.byKey(E2eKeys.signUpSubmit));
        await $(E2eKeys.signUpSubmit).tap();

        logStep(
          'in: the first-steps page, and a header that no longer '
          'offers Sign in',
        );
        await $(E2eKeys.onboardingPage).waitUntilVisible();
        await waitGone(
          $,
          find.byKey(E2eKeys.signInEntry),
          'the signed-out header',
        );
      });
    },
  );
}
