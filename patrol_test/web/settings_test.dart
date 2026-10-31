// The settings screen, end to end, in the real web client signed in as white.
// No seed and no opponent: a fresh account's own settings are the whole
// subject, which is why this file carries no `e2e-needs` marker.
//
// What only a browser and a real server can show, and no widget test reaches:
//
//  * `/settings/<slug>` is a real address — the five sections this test walks
//    are opened by their URL, the way a notification or a help page links to
//    them, through the app's own router rather than a pumped widget.
//  * The "Saved" toast is the server's receipt. `UserSettingsNotifier` bumps
//    the tick only after `PUT /user/@me/settings` returns, and bumps the error
//    tick when it does not — so a toast reading "Saved" means the row went out
//    over HTTP, was accepted, and came back (EG-675's preference rides on that
//    same write).
//  * The sidebar is in reach at the bottom of the longest section (EG-678):
//    the notification matrix is scrolled to its end and the eighth entry is
//    clicked from there, which is the click that used to need a scroll back up.
//  * The two filled card headers (EG-677): the verification chip in Payments —
//    "Not verified", which is what this account is — and the Notifications
//    header's link, which lands on the centre.
//  * Move sounds says "Coming soon" rather than offering a switch (EG-676),
//    and the close-account card names a balance (EG-679).
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/settings/presentation/settings_section.dart';

import '../support/fairplay.dart' show openPath;
import '../support/finders.dart' show waitGone;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/waits.dart';

/// `/settings/<slug>`, for the section the sidebar calls [section].
String _path(SettingsSection section) => '/settings/${section.slug}';

void main() {
  patrolTest(
    'the settings screen opens every section by its own address, saves a '
    'preference through the server, and keeps its navigation in reach at the '
    'bottom of the longest section',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();

      final t = AppLocale.en.buildSync().settings;

      await runRealApp($, () async {
        await signInAsWhite($);

        logStep('opening Game preferences by its address');
        await openPath($, _path(.game));
        await $(t.game.title).waitUntilVisible();

        logStep('move sounds are named as unbuilt, not offered as a switch');
        await $(t.game.moveSounds).waitUntilVisible();
        expect($(t.comingSoon).exists, isTrue);

        logStep('turning premove off');
        await $(E2eKeys.settingsToggle('premove')).tap();

        logStep('waiting for the server\'s receipt');
        await $(t.savedToast).waitUntilVisible();
        expect(
          $(t.saveFailedToast).exists,
          isFalse,
          reason: 'the PUT was accepted, so the error toast must stay away',
        );

        logStep('the notifications header links to the centre');
        await openPath($, _path(.notifications));
        await $(t.notifications.previewCenter).waitUntilVisible();
        await $(t.notifications.previewCenter).tap();
        // The centre, not the settings card that links to it: both carry the
        // word "Notifications", so the matrix leaving is the proof.
        await waitGone(
          $,
          find.text(t.notifications.weeklyDigest),
          'the notification matrix',
        );
        await $(
          AppLocale.en.buildSync().notifications.notificationsCard.title,
        ).waitUntilVisible();

        logStep('back to the matrix, and down to the end of it');
        await openPath($, _path(.notifications));
        await $(t.notifications.weeklyDigest).waitUntilVisible();
        await $.tester.dragUntilVisible(
          $(t.notifications.weeklyDigest).first,
          $(t.notifications.types.yourMove.label).first,
          const Offset(0, -120),
        );
        await $.pump();

        logStep('the sidebar is still there at the bottom of it');
        await $(E2eKeys.settingsNav(SettingsSection.payments.slug)).tap();
        await $(t.payments.title).waitUntilVisible();

        logStep('the payments header carries the verification standing');
        expect(
          $(AppLocale.en.buildSync().kyc.settingsNotStarted).exists,
          isTrue,
          reason: 'this account has filed no identity check',
        );

        logStep('the sessions list knows this device');
        await openPath($, _path(.security));
        await $(t.security.sessions).waitUntilVisible();
        await $(t.security.thisDevice).waitUntilVisible();

        logStep('the close-account card names the balance');
        await openPath($, _path(.closeAccount));
        await $(t.danger.withdrawFirst).waitUntilVisible();
        await $(find.textContaining(r'Your balance is $')).waitUntilVisible();
      });
    },
  );
}
