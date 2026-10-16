// e2e-needs: sponsor campaign
//
// A brand builds a campaign and launches an event from it, in the real web
// client signed in as white, the Owner of the brand. On the draft "Series"
// campaign white reads the five checks, opens Add events and finds the youth
// event dimmed with its reason while the ordinary one can be added, sees Launch
// held back by the package floor, raises the prize boost to reach it and
// launches. The campaign then reads LIVE with its end date, and "+ New event"
// leads to the launch page, where the wizard's own rail takes white back to a
// step he has passed — and a youth event is refused by the sentence the server
// stands behind.
//
// The brand is the back repo's scripts/e2e-sponsor.sh with the role `campaign`:
// black holds the budget (◎5,000), the draft is "Nordwing Series E2E" under the
// Series package (floor ◎2,500, boost ◎1,000 and missions ◎400), and the
// brand's upcoming "#12" and "Nordwing Juniors Open" (a youth event) are both
// scheduled.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';

import '../support/fairplay.dart' show openPath;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/viewport.dart';
import '../support/waits.dart';

/// Every [Text] under [key], joined, or null while [key] is not on screen.
String? _textUnder(Key key) {
  final texts = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Text),
  );

  if (texts.evaluate().isEmpty) return null;

  return texts.evaluate().map((e) => (e.widget as Text).data ?? '').join(' | ');
}

/// The gold button reading [label] (the last one, when a dialog stands over a
/// page that has one of its own).
Finder _goldButton(String label) => find.widgetWithText(GoldButton, label).last;

/// Whether the gold button reading [label] is on screen and can be pressed:
/// a button without an action is drawn at under full opacity.
bool _isEnabled(String label) {
  final button = find.widgetWithText(GoldButton, label);

  if (button.evaluate().isEmpty) return false;

  final drawn = find.descendant(
    of: button.last,
    matching: find.byType(Opacity),
  );

  return drawn.evaluate().isNotEmpty &&
      (drawn.evaluate().first.widget as Opacity).opacity == 1;
}

/// Waits for [finder] to match nothing.
Future<void> _waitGone(PatrolIntegrationTester $, Finder finder, String what) =>
    waitUntil($, () => finder.evaluate().isEmpty, () => '$what to go');

/// Waits for the gold button reading [label] to be enabled, then presses it.
Future<void> _press(PatrolIntegrationTester $, String label) async {
  await waitUntil(
    $,
    () => _isEnabled(label),
    () => 'the "$label" button to be on screen and enabled',
  );
  await $.tester.ensureVisible(_goldButton(label));
  await $.pump();
  await $(_goldButton(label)).tap();
}

void main() {
  patrolTest(
    'a brand reads a draft campaign\'s checks, adds an event the server '
    'allows, raises the boost to the package floor, launches, and starts '
    'a new event from it',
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
          sponsorCampaign,
          sponsorCampaignId,
          sponsorYouthEvent,
          sponsorSeriesMin,
        ].every((v) => v.isNotEmpty),
        isTrue,
        reason:
            'pass E2E_SPONSOR_CAMPAIGN, E2E_SPONSOR_CAMPAIGN_ID, '
            'E2E_SPONSOR_YOUTH_EVENT and E2E_SPONSOR_SERIES_MIN (the '
            '`campaign` role of scripts/e2e-sponsor.sh)',
      );

      final t = AppLocale.en.buildSync();
      final campaigns = t.sponsor.brand.campaigns;
      final available = campaigns.detail.available;
      final wizard = t.tournaments.wizard;

      await runRealApp($, () async {
        await signInAsWhite($);

        // The sign-in returns when Submit is tapped; an address opened before
        // the login finishes is overwritten by its redirect to the lobby.
        await $(BalancePill).waitUntilExists();

        logStep('opening the draft campaign $sponsorCampaign');
        await openPath($, '/brand/$sponsorSlug/campaigns/$sponsorCampaignId');
        await $(E2eKeys.campaignChecks).waitUntilExists();

        logStep('the five checks, one row per gate');
        for (final gate in [1, 2, 3, 4, 5]) {
          expect(
            find.byKey(E2eKeys.campaignCheck(gate)).evaluate(),
            isNotEmpty,
            reason: 'gate $gate has no row in the checks block',
          );
        }

        logStep('the package floor holds Launch back');
        await $(
          RegExp(
            'Below the package minimum: raise the budget to ◎'
            '${_grouped(sponsorSeriesMin)}',
          ),
        ).waitUntilExists();
        expect(
          _isEnabled(campaigns.launch),
          isFalse,
          reason: 'Launch is pressable below the package minimum',
        );

        logStep('Add events: the youth event is dimmed, the ordinary one not');
        await tapInView($, $(E2eKeys.campaignAddEvents));
        await $(E2eKeys.availableEventRow(sponsorUpcomingId)).waitUntilExists();

        final youthRow = find.ancestor(
          of: find.text(sponsorYouthEvent),
          matching: find.byType(InkWell),
        );

        double opacityOf(Finder row) => $.tester
            .widget<Opacity>(
              find.descendant(of: row, matching: find.byType(Opacity)).first,
            )
            .opacity;

        expect(youthRow.evaluate(), isNotEmpty, reason: 'no youth event row');
        expect(
          opacityOf(youthRow),
          lessThan(1),
          reason: '"$sponsorYouthEvent" is not dimmed in the add-events list',
        );
        expect(
          find.text(available.youthMoneyMission).evaluate(),
          isNotEmpty,
          reason: 'the youth row does not say why it is blocked',
        );
        expect(
          opacityOf(find.byKey(E2eKeys.availableEventRow(sponsorUpcomingId))),
          1,
          reason: '"$sponsorUpcoming" is dimmed though nothing blocks it',
        );

        logStep('a tap on the blocked row picks nothing');
        await $.tester.tap(youthRow.first);
        await $.pump(const Duration(milliseconds: 300));
        expect(
          find.text(available.submitNone).evaluate(),
          isNotEmpty,
          reason: 'tapping the blocked youth event selected it',
        );

        logStep('adding $sponsorUpcoming');
        await $(E2eKeys.availableEventRow(sponsorUpcomingId)).tap();
        await $(available.submit(n: 1)).waitUntilExists();
        await $(E2eKeys.availableEventsSubmit).tap();
        await _waitGone(
          $,
          find.byKey(E2eKeys.availableEventsSubmit),
          'the add-events dialog',
        );
        await $(sponsorUpcoming).waitUntilExists();

        logStep(
          'raising the prize boost so boost and missions reach the floor',
        );
        await tapInView($, $(campaigns.edit));
        await $(campaigns.editTitle).waitUntilExists();

        // Missions are ◎400 of the ◎2,500 floor, so the boost is the rest.
        final boost = int.parse(sponsorSeriesMin) - 400;

        await $(Dialog).$(TextFormField).first.enterText('$boost');
        await $(campaigns.save).tap();
        await _waitGone($, find.text(campaigns.editTitle), 'the edit dialog');

        logStep('the floor is reached: no blocker, and Launch is pressable');
        await waitUntil(
          $,
          () =>
              find
                  .textContaining('Below the package minimum')
                  .evaluate()
                  .isEmpty &&
              _isEnabled(campaigns.launch),
          () => 'the package-minimum blocker to go and Launch to be enabled',
        );

        logStep('launching');
        await _press($, campaigns.launch);

        logStep('the campaign is live and says when it ends');
        await $(campaigns.status.live).waitUntilExists();
        await waitUntil(
          $,
          () => (_textUnder(E2eKeys.campaignTerm) ?? '').contains('Ends '),
          () =>
              'the campaign term to say "Ends {date}" (it reads '
              '${_textUnder(E2eKeys.campaignTerm)})',
        );

        logStep('+ New event leads to the launch page');
        await tapInView($, $(E2eKeys.campaignNewEvent));
        await _press($, t.sponsor.launch.preflight.continueLabel);

        logStep('the wizard: name, then Continue to prizes and sponsorship');
        await $(wizard.format.subtitle).waitUntilExists();
        await $(Dialog).$(TextFormField).first.enterText('Nordwing Youth Cup');
        await _press($, wizard.continueLabel);
        await $(wizard.prizes.subtitle).waitUntilExists();
        await _press($, wizard.continueLabel);
        await $(wizard.sponsor.subtitle).waitUntilExists();

        logStep('the rail inside the wizard takes a passed dot back to prizes');
        await $(E2eKeys.launchRailStep(3)).tap();
        await $(wizard.prizes.subtitle).waitUntilExists();

        logStep('forward again, to the rules, and tick Youth');
        await _press($, wizard.continueLabel);
        await $(wizard.sponsor.subtitle).waitUntilExists();
        await _press($, wizard.continueLabel);
        await $(wizard.rules.subtitle).waitUntilExists();
        await tapInView($, $(E2eKeys.wizardYouthSwitch).$(MiniSwitch));
        await _press($, wizard.continueLabel);

        logStep('submitting: the campaign pays money missions, so no youth');
        await $(wizard.review.subtitle).waitUntilExists();
        await _press($, wizard.review.createFree);
        await $(E2eKeys.wizardRefusal).waitUntilExists();

        expect(
          $.tester.widget<Text>(find.byKey(E2eKeys.wizardRefusal)).data,
          t.tournaments.createRefused.youthMoneyMission,
          reason: 'the refusal is not the youth-money-mission sentence',
        );
      });
    },
  );
}

/// [plain] digits with a thousands comma, the way the app prints money.
String _grouped(String plain) =>
    plain.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
