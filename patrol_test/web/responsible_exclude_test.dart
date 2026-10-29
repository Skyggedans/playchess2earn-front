// e2e-needs: wallet
//
// The strongest step the product offers, end to end, in the real web client
// signed in as white — and not taken. White opens the responsible-play screen
// and asks for a self-exclusion: the dialog names the money it is talking
// about (EG-651, which it did not until then), holds its confirm button dead
// until both locks agree, and offers the way out it was designed with. White
// takes the way out.
//
// The exclusion is deliberately never confirmed. It cannot be undone, and
// confirming it would end the seed's own account for every later step of the
// run — so what this proves is that the gate holds and the money is named,
// which is exactly what the screen is for.
//
// On the wallet seed (the back repo's scripts/e2e-wallet.sh, role `withdraw`)
// because that is the stand where white has a balance to be named at all: the
// dialog's figures come from the wallet, and on a fresh account every one of
// them would be zero and the test would prove nothing.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart' show dollars, openPath;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';
import '../support/wallet.dart';

void main() {
  patrolTest(
    'the self-exclusion dialog names the balance and will not confirm until '
    'both locks agree, and the way out is taken instead',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireWallet();

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        await signInAsWhite($);

        // The shell first: signing in only submits the form, and its own
        // redirect to the lobby would overwrite a route asked for before it
        // lands — which is exactly what it did the first time this ran.
        await $(E2eKeys.navTournaments).waitUntilExists();

        logStep('opening the responsible-play screen');
        await openPath($, '/settings/responsible-play');

        // Exists, then scrolled to: the responsible-play page is longer than
        // the window and the self-exclusion card is near its bottom, so a wait
        // for a *visible* title times out on a page that is perfectly correct.
        final open = $(E2eKeys.rgExcludeOpen(6));

        await open.waitUntilExists();
        await $.tester.ensureVisible(open.first);

        logStep('asking for a six-month exclusion');
        await open.tap();

        logStep('the dialog names what is spendable, rather than no figure');
        await $(dollars(walletAvailable)).waitUntilExists();

        logStep('and will not confirm on the word alone');
        await $(
          find.byType(TextField),
        ).enterText(t.responsible.exclusion.confirmWord);

        final confirm = find.descendant(
          of: find.byKey(E2eKeys.rgExcludeConfirm),
          matching: find.byType(GestureDetector),
        );

        expect(
          $.tester.widget<GestureDetector>(confirm.first).onTap,
          isNull,
          reason: 'the typed word is one lock of two',
        );

        logStep('taking the way out instead of the exclusion');
        final out = $(E2eKeys.rgExcludeTimeoutInstead);

        await out.waitUntilExists();
        await $.tester.ensureVisible(out.first);
        await out.tap();

        // Back on the screen, with an active break rather than a closed
        // account: the timeout is the thing this dialog exists to offer.
        await $(t.responsible.timeout.title).waitUntilExists();
      });
    },
  );
}
