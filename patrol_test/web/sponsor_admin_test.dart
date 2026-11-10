// e2e-needs: sponsor admin
//
// The platform's sponsor review, in the real web client signed in as white —
// this time an administrator. He opens "Sponsor review" from the account menu,
// verifies the brand that registered ("Skyline E2E") and approves the quiz that
// "Nordwing Quiz Drive" submitted; both lists then say nothing is waiting. The
// test then reads that campaign over HTTP, as white (an Analyst of Nordwing),
// and finds it no longer held back because its quiz is unreviewed.
//
// The brand is the back repo's scripts/e2e-sponsor.sh with the role `admin`:
// white holds the ADMIN role, black registered "Skyline E2E" and submitted the
// quiz.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';

import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/waits.dart';

/// Whether [key] is on screen right now.
bool _onScreen(Key key) => find.byKey(key).evaluate().isNotEmpty;

void main() {
  patrolTest(
    'an administrator verifies a brand and approves a quiz from the sponsor '
    'review, and the quiz no longer holds its campaign back',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireSponsor();

      expect(
        [
          sponsorPendingBrand,
          sponsorPendingSlug,
          sponsorQuizCampaignId,
          sponsorQuizTitle,
        ].every((v) => v.isNotEmpty),
        isTrue,
        reason:
            'pass E2E_SPONSOR_PENDING_BRAND, E2E_SPONSOR_PENDING_SLUG, '
            'E2E_SPONSOR_QUIZ_CAMPAIGN_ID and E2E_SPONSOR_QUIZ_TITLE (the '
            '`admin` role of scripts/e2e-sponsor.sh)',
      );

      final missionId = await _pendingQuizId();
      final campaignPath =
          '/brands/$sponsorSlug/campaigns/$sponsorQuizCampaignId';

      expect(
        _blockers(await whiteGet(campaignPath)),
        contains('QUIZ_NOT_REVIEWED'),
        reason: 'before the review the quiz must hold the campaign back',
      );

      await runRealApp($, () async {
        await signInAsWhite($);

        // The sign-in answers a moment later and sends the app to the lobby;
        // the menu is drawn once the session is there.
        await $(BalancePill).waitUntilExists();

        logStep('white opens "Sponsor review" from the account menu');
        await $(E2eKeys.userAccountButton).tap();
        await $(E2eKeys.userMenuSponsorReview).tap();

        logStep('the brand and the quiz are waiting');
        await $(
          E2eKeys.adminSponsorsBrandVerify(sponsorPendingSlug),
        ).waitUntilExists();
        await $(sponsorPendingBrand).waitUntilExists();
        await $(E2eKeys.adminSponsorsQuizApprove(missionId)).waitUntilExists();
        await $(sponsorQuizTitle).waitUntilExists();

        logStep('white verifies $sponsorPendingBrand');
        await $(E2eKeys.adminSponsorsBrandVerify(sponsorPendingSlug)).tap();
        await waitUntil(
          $,
          () => _onScreen(E2eKeys.adminSponsorsEmptyBrands),
          () => 'the brands list to say nothing is waiting',
        );

        logStep('white approves "$sponsorQuizTitle"');
        await $(E2eKeys.adminSponsorsQuizApprove(missionId)).tap();
        await waitUntil(
          $,
          () => _onScreen(E2eKeys.adminSponsorsEmptyQuizzes),
          () => 'the quizzes list to say nothing is waiting',
        );
      });

      expect(
        _blockers(await whiteGet(campaignPath)),
        isNot(contains('QUIZ_NOT_REVIEWED')),
        reason: 'the approved quiz must stop holding the campaign back',
      );
    },
  );
}

/// The id of the one quiz waiting for review, as the server lists it.
Future<int> _pendingQuizId() async {
  final pending = await whiteGet('/admin/sponsors/quizzes/pending');
  final quizzes = (pending! as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .where((q) => q['title'] == sponsorQuizTitle);

  expect(
    quizzes,
    hasLength(1),
    reason: '"$sponsorQuizTitle" must be waiting for review: $pending',
  );

  return (quizzes.single['missionId'] as num).toInt();
}

/// The launch blockers a campaign read carries, by their wire names.
List<String> _blockers(Object? campaign) =>
    ((campaign! as Map<String, dynamic>)['launchBlockers'] as List<dynamic>? ??
            const [])
        .map((b) => b.toString())
        .toList();
