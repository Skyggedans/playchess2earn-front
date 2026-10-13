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
// messages from anyone).
//
// The brand is the back repo's scripts/e2e-sponsor.sh with the role
// `visitor`: black registers it, it is verified by SQL, and it gets a live
// arena, an upcoming event (two hours out) and a past event white won.
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/messages/presentation/pages/conversation_page.dart';

import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/waits.dart';

/// A money figure grouped by thousands: `1,500`, `24,500.50`.
final _grouped = RegExp(r'^\d{1,3}(,\d{3})+(\.\d{2})?$');

/// A live row's time left: `ends in 44 min` (the seed's arena runs 45).
final _timeLeft = RegExp(r'^ends in \d+ min$');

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

        logStep('the live arena says how long it has left');
        await waitUntil(
          $,
          () => find.textContaining(_timeLeft).evaluate().isNotEmpty,
          () => 'a live row reading "ends in N min"',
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
      });
    },
  );
}
