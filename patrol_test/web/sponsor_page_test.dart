// e2e-needs: sponsor visitor
//
// A brand's public page as a player meets it, end to end, in the real web
// client signed in as white. White finds the brand from the tournaments
// schedule, by the band over its events, and its page says what the design
// says it should: "Official partner" beside a verified brand's mark, the
// person behind the brand by name with a line for their role, the past event
// with its winner — white — and a pool grouped by thousands. White is not a
// member, so "Create tournament" is not on offer. Copying the promo code says
// so, and "Message" opens a conversation with the person (black, who takes
// messages from anyone). The page also leads with the arena that is running:
// a LIVE NOW card whose Watch opens the arena itself; lists the finished event
// under "Recent results" and heads its list "Tournaments by {brand}". The
// sponsors page then lays out the mission catalog in its five groups, with the
// list of what no mission ever pays for.
//
// The brand is the back repo's scripts/e2e-sponsor.sh with the role
// `visitor`: black registers it, it is verified by SQL, and it gets a live
// arena, an upcoming event (two hours out) and a past event white won.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/messages/presentation/pages/conversation_page.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/pages/tournament_page.dart';

import '../support/fairplay.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/waits.dart';

/// A money figure grouped by thousands: `1,500`, `24,500.50`.
final _grouped = RegExp(r'^\d{1,3}(,\d{3})+(\.\d{2})?$');

/// The running arena's time left, inside the LIVE NOW card's line of facts
/// (`5+0 · ends in 44 min · 0 players`; the seed's arena runs 45).
final _timeLeft = RegExp(r'ends in \d+ min');

/// The catalog's five groups, in the order the page draws them.
const _categories = ['PRESENCE', 'AUDIENCE', 'SKILL', 'BRAND', 'ADVOCACY'];

void main() {
  patrolTest(
    'a visitor finds a brand from the schedule, reads its page, copies its '
    'code and messages the person behind it',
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

        logStep('the hero claims the partnership for a verified brand');
        await $(
          t.sponsor.page
              .officialPartner(industry: 'Aviation · travel')
              .toUpperCase(),
        ).waitUntilExists();

        logStep('the person behind it is $sponsorPersonName, its owner');
        await $(sponsorPersonName).waitUntilExists();
        await $(t.sponsor.person.roleOwner).waitUntilExists();

        expect(
          $(E2eKeys.sponsorPersonCreateTournament).exists,
          isFalse,
          reason: 'a visitor who is not a member must not be offered a launch',
        );

        logStep('the running arena has its LIVE NOW card');
        await $(E2eKeys.sponsorFeaturedLive).waitUntilExists();

        logStep('the live arena says how long it has left');
        await waitUntil(
          $,
          () => find.textContaining(_timeLeft).evaluate().isNotEmpty,
          () => 'the LIVE NOW card reading "ends in N min"',
        );

        logStep('the past event names its winner, $whiteNickname');
        await $(
          t.sponsor.events.wonBy(nickname: whiteNickname),
        ).waitUntilExists();

        expect(
          find.textContaining(_grouped),
          findsWidgets,
          reason:
              'the pool and the biggest prize fund are grouped by '
              'thousands',
        );

        await copyPromoCode($, t.sponsor.perk.copied);

        logStep('the list is headed by the brand\'s name');
        await $(t.sponsor.events.title(brand: sponsorName)).waitUntilExists();

        logStep('the running arena leads the page, as a LIVE NOW card');
        await showOnScreen($, $(E2eKeys.sponsorFeaturedLive));
        expect(
          $(E2eKeys.sponsorFeaturedLive).$(sponsorLive),
          findsOneWidget,
          reason: 'the featured card names the running arena, $sponsorLive',
        );

        logStep('the finished event is under "Recent results"');
        await showOnScreen($, $(E2eKeys.sponsorRecentResults));
        expect(
          $(E2eKeys.sponsorRecentResults).$(t.sponsor.events.recentResults),
          findsOneWidget,
        );
        expect(
          $(E2eKeys.sponsorRecentResults).$(sponsorPast),
          findsOneWidget,
          reason: 'the past event, $sponsorPast, is listed in Recent results',
        );

        logStep('Watch opens the arena itself');
        await tapOnScreen($, $(E2eKeys.sponsorFeaturedWatch));
        await $(TournamentPage).waitUntilExists();
        logStep('the tournament page is open');
        await $(sponsorLive).waitUntilExists();

        await openPath($, '/sponsor/$sponsorSlug');
        await $(E2eKeys.sponsorPerkCode).waitUntilExists();

        logStep('messaging the person behind the brand');
        await tapOnScreen($, $(E2eKeys.sponsorPersonMessage));
        await $(ConversationPage).waitUntilExists();

        await waitUntil(
          $,
          () => find
              .descendant(
                of: find.byType(ConversationPage),
                matching: find.text(blackNickname),
              )
              .evaluate()
              .isNotEmpty,
          () => 'the conversation to be with $blackNickname',
        );

        logStep('the conversation is open with $blackNickname');

        logStep('the sponsors page lays out the mission catalog');
        await openPath($, '/sponsors');
        await $(E2eKeys.sponsorCatalog).waitUntilExists();

        for (final category in _categories) {
          await $(E2eKeys.sponsorCatalogGroup(category)).waitUntilExists();
        }

        expect(
          $(E2eKeys.sponsorBanList).exists,
          isTrue,
          reason: 'the list of what no mission pays for sits with the catalog',
        );
        logStep('five groups and the ban list are on the page');
      });
    },
  );
}
