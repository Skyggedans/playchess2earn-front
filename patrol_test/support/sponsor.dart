import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import 'waits.dart';

/// What the back repo's `scripts/e2e-sponsor.sh` seeded, passed by
/// `tool/e2e_web.sh` to a file marked `// e2e-needs: sponsor <role>`.
const sponsorSlug = String.fromEnvironment('E2E_SPONSOR_SLUG');
const sponsorName = String.fromEnvironment('E2E_SPONSOR_NAME');
const sponsorPersonName = String.fromEnvironment('E2E_SPONSOR_PERSON_NAME');
const sponsorPerk = String.fromEnvironment('E2E_SPONSOR_PERK');
const whiteNickname = String.fromEnvironment('E2E_WHITE_NICKNAME');

/// Fails at once, by name, when the seed did not reach the test — before a
/// wait for a brand band that would time out a minute later for no visible
/// reason.
void requireSponsor() {
  expect(
    [
      sponsorSlug,
      sponsorName,
      sponsorPersonName,
      sponsorPerk,
      whiteNickname,
    ].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_SPONSOR_SLUG, E2E_SPONSOR_NAME, '
        'E2E_SPONSOR_PERSON_NAME, E2E_SPONSOR_PERK and E2E_WHITE_NICKNAME '
        '(scripts/e2e-sponsor.sh and scripts/e2e-accounts.sh print them)',
  );
}

/// From any page with the header menu to the seeded brand's page, the way a
/// player gets there: the tournaments schedule, then the band over the brand's
/// group of events.
///
/// The schedule opens on today, and the seeded event starts two hours from
/// now — so a run started in the last two hours before midnight finds no band.
Future<void> openSponsorPage(PatrolIntegrationTester $) async {
  logStep('opening the tournaments schedule');
  await $(E2eKeys.navTournaments).tap();

  logStep('waiting for the band over $sponsorName\'s events');

  final band = $(E2eKeys.lobbyBrandBand(sponsorSlug));

  await band.waitUntilExists();
  await $.tester.ensureVisible(band.first);
  await $.pump();
  await band.tap();

  logStep('waiting for the brand page');
  await $(E2eKeys.sponsorPerkCode).waitUntilExists();
}

/// Scrolls [finder]'s first match on screen and taps it.
///
/// A brand page is taller than the window, and Patrol's `tap()` waits for its
/// target to be visible without scrolling to it.
Future<void> tapOnScreen(PatrolIntegrationTester $, PatrolFinder finder) async {
  await finder.waitUntilExists();
  await $.tester.ensureVisible(finder.first);
  await $.pump();
  await finder.tap();
}

/// Copies the brand's promo code and waits for the card to say so.
Future<void> copyPromoCode(PatrolIntegrationTester $, String copied) async {
  logStep('copying the promo code $sponsorPerk');
  await tapOnScreen($, $(E2eKeys.sponsorPerkCode));
  await $(copied).waitUntilExists();
}
