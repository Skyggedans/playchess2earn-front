// e2e-needs: sponsor member
//
// What a brand's page tells the brand, end to end, in the real web client
// signed in as white — this time a finance member of the brand. White opens
// the page from the tournaments schedule and copies its promo code. On the
// brand's own dashboard the visit and the copy are each counted once: the
// page sends both to the server (EG-554), and until it did "Page opens" and
// "Perk copies" read zero for every brand. Back on the public page, a member
// who can spend is offered "Create tournament", and it opens the brand's
// launch flow.
//
// The brand is the back repo's scripts/e2e-sponsor.sh with the role `member`:
// black registers it and holds its budget, white is added as a finance
// member, and it gets one upcoming event (two hours out).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brand_launch_page.dart';

import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/waits.dart';

/// The text of the dashboard figure under [key], or null while it is not on
/// screen.
String? _figure(PatrolIntegrationTester $, Key key) {
  final finder = find.byKey(key);

  return finder.evaluate().isEmpty ? null : $.tester.widget<Text>(finder).data;
}

void main() {
  patrolTest(
    'a member\'s visit and copy reach the brand\'s dashboard, and Create '
    'tournament opens the launch',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireSponsor();

      final t = AppLocale.en.buildSync();

      await runRealApp($, () async {
        await signInAsWhite($);
        await openSponsorPage($);
        await copyPromoCode($, t.sponsor.perk.copied);

        logStep('a finance member is offered Create tournament');
        await $(E2eKeys.sponsorPersonCreateTournament).waitUntilExists();

        logStep('to the dashboard: the sponsors page, then the brand');
        // The copy scrolled the page; the hero's button is above the fold.
        await tapOnScreen($, $(t.sponsor.page.becomeSponsor));
        await tapOnScreen($, $(t.sponsor.packages.registerBrand));
        await tapOnScreen($, $(sponsorName));

        logStep('waiting for one page open and one copy on the dashboard');
        await waitUntil(
          $,
          () =>
              _figure($, E2eKeys.brandReachPageOpens) == '1' &&
              _figure($, E2eKeys.brandReachPerkCopies) == '1',
          () =>
              'Page opens 1 and Perk copies 1 (it shows '
              '${_figure($, E2eKeys.brandReachPageOpens)} and '
              '${_figure($, E2eKeys.brandReachPerkCopies)})',
        );

        logStep('back to the public page, and Create tournament');
        await tapOnScreen($, $(t.sponsor.brand.viewPublicPage));
        await tapOnScreen($, $(E2eKeys.sponsorPersonCreateTournament));
        await $(BrandLaunchPage).waitUntilExists();

        logStep('the brand\'s launch flow is open');
      });
    },
  );
}
