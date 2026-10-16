import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import 'fairplay.dart';
import 'session.dart';
import 'wallet.dart';
import 'waits.dart';

/// What the back repo's `scripts/e2e-sponsor.sh` seeded, passed by
/// `tool/e2e_web.sh` to a file marked `// e2e-needs: sponsor <role>`.
const sponsorSlug = String.fromEnvironment('E2E_SPONSOR_SLUG');
const sponsorName = String.fromEnvironment('E2E_SPONSOR_NAME');
const sponsorPersonName = String.fromEnvironment('E2E_SPONSOR_PERSON_NAME');
const sponsorPerk = String.fromEnvironment('E2E_SPONSOR_PERK');
const whiteNickname = String.fromEnvironment('E2E_WHITE_NICKNAME');

/// The three seeded events' names and ids (every role).
const sponsorUpcoming = String.fromEnvironment('E2E_SPONSOR_UPCOMING');
const sponsorPast = String.fromEnvironment('E2E_SPONSOR_PAST');
const sponsorLive = String.fromEnvironment('E2E_SPONSOR_LIVE');
const sponsorUpcomingId = String.fromEnvironment('E2E_SPONSOR_UPCOMING_ID');
const sponsorPastId = String.fromEnvironment('E2E_SPONSOR_PAST_ID');
const sponsorLiveId = String.fromEnvironment('E2E_SPONSOR_LIVE_ID');

/// What the `missions`, `owner`, `campaign` and `admin` roles add; empty under
/// the others (see the header of the back repo's `scripts/e2e-sponsor.sh`).
const sponsorCampaign = String.fromEnvironment('E2E_SPONSOR_CAMPAIGN');
const sponsorCampaignId = String.fromEnvironment('E2E_SPONSOR_CAMPAIGN_ID');
const sponsorPuzzleAFen = String.fromEnvironment('E2E_SPONSOR_PUZZLE_A_FEN');
const sponsorPuzzleAUci = String.fromEnvironment('E2E_SPONSOR_PUZZLE_A_UCI');
const sponsorPuzzleBFen = String.fromEnvironment('E2E_SPONSOR_PUZZLE_B_FEN');
const sponsorPuzzleBUci = String.fromEnvironment('E2E_SPONSOR_PUZZLE_B_UCI');
const sponsorReward = String.fromEnvironment('E2E_SPONSOR_REWARD');
const sponsorFundLeft = String.fromEnvironment('E2E_SPONSOR_FUND_LEFT');
const sponsorFundTotal = String.fromEnvironment('E2E_SPONSOR_FUND_TOTAL');
const sponsorPastPaid = String.fromEnvironment('E2E_SPONSOR_PAST_PAID');
const sponsorLaunched = String.fromEnvironment('E2E_SPONSOR_LAUNCHED');
const sponsorLaunchReserve = String.fromEnvironment(
  'E2E_SPONSOR_LAUNCH_RESERVE',
);
const sponsorQuizCampaign = String.fromEnvironment('E2E_SPONSOR_QUIZ_CAMPAIGN');
const sponsorQuizCampaignId = String.fromEnvironment(
  'E2E_SPONSOR_QUIZ_CAMPAIGN_ID',
);
const sponsorQuizTitle = String.fromEnvironment('E2E_SPONSOR_QUIZ_TITLE');
const sponsorYouthEvent = String.fromEnvironment('E2E_SPONSOR_YOUTH_EVENT');
const sponsorSeriesMin = String.fromEnvironment('E2E_SPONSOR_SERIES_MIN');
const sponsorPendingBrand = String.fromEnvironment('E2E_SPONSOR_PENDING_BRAND');
const sponsorPendingSlug = String.fromEnvironment('E2E_SPONSOR_PENDING_SLUG');

/// The backend the app talks to, from `patrol_test/e2e.json`.
const _baseUrl = String.fromEnvironment('baseUrl');

/// How long one request of the test's own may take.
const _requestTimeout = Duration(seconds: 20);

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
      sponsorUpcoming,
      sponsorPast,
      sponsorLive,
      _baseUrl,
    ].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_SPONSOR_SLUG, E2E_SPONSOR_NAME, '
        'E2E_SPONSOR_PERSON_NAME, E2E_SPONSOR_PERK, E2E_SPONSOR_UPCOMING, '
        'E2E_SPONSOR_PAST, E2E_SPONSOR_LIVE and E2E_WHITE_NICKNAME '
        '(scripts/e2e-sponsor.sh and scripts/e2e-accounts.sh print them) and '
        'baseUrl (patrol_test/e2e.json)',
  );
}

/// From any page with the header menu to the seeded brand's page, the way a
/// player gets there: the tournaments schedule, then the band over the brand's
/// group of events.
///
/// The schedule opens on today, and the seeded event starts two hours from
/// now — so a run started in the last two hours before midnight finds no band.
/// Such a run opens the page by its address instead, and says so: the band is
/// the one step it cannot take.
Future<void> openSponsorPage(PatrolIntegrationTester $) async {
  if (DateTime.now().hour >= 22) {
    logStep(
      'it is past 22:00, so the upcoming event falls on tomorrow\'s schedule '
      'and carries no band today: opening /sponsor/$sponsorSlug by address',
    );
    await openPath($, '/sponsor/$sponsorSlug');
    await $(E2eKeys.sponsorPerkCode).waitUntilExists();

    return;
  }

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

/// Scrolls [finder]'s first match on screen without touching it — for a block
/// whose middle is a button or a row (a tap there would press it).
Future<void> showOnScreen(
  PatrolIntegrationTester $,
  PatrolFinder finder,
) async {
  await finder.waitUntilExists();
  await $.tester.ensureVisible(finder.first);
  await $.pump();
}

/// Copies the brand's promo code and waits for the card to say so.
Future<void> copyPromoCode(PatrolIntegrationTester $, String copied) async {
  logStep('copying the promo code $sponsorPerk');
  await tapOnScreen($, $(E2eKeys.sponsorPerkCode));
  await $(copied).waitUntilExists();
}

/// A GET [path] as white, the way the app would send it; fails the test on any
/// answer but 200 and returns the decoded JSON.
Future<Object?> whiteGet(String path) async {
  final response = await http
      .get(
        Uri.parse('$_baseUrl$path'),
        headers: {'Authorization': 'Bearer ${await signInAs(whiteEmail)}'},
      )
      .timeout(_requestTimeout);

  expect(response.statusCode, 200, reason: 'GET $path: ${response.body}');

  return jsonDecode(response.body);
}

/// A POST [path] as white with a JSON [body], for what the player does on the
/// page that the test plays over HTTP (a solved puzzle, say); fails the test
/// on any answer but 200 and returns the decoded JSON, null for an empty body.
Future<Object?> whitePost(String path, {Map<String, Object?>? body}) async {
  final response = await http
      .post(
        Uri.parse('$_baseUrl$path'),
        headers: {
          'Authorization': 'Bearer ${await signInAs(whiteEmail)}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body ?? const <String, Object?>{}),
      )
      .timeout(_requestTimeout);

  expect(response.statusCode, 200, reason: 'POST $path: ${response.body}');

  return response.body.isEmpty ? null : jsonDecode(response.body);
}
