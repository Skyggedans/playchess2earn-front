// e2e-needs: sponsor packages
//
// A visitor who is not signed in picks the Series package on /sponsors and is
// carried through to a campaign under it: the router sends him to the sign-in
// page remembering `/brand?package=series`, he signs in as white and lands
// back there with the package still in the address, registers his first brand
// "Aurora E2E" (white has none under the role `packages`), sees the new
// campaign dialog open with the Series chip and its floor, creates the
// campaign and reads "Series Partner · 30 days" in its header.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart' show openPath;
import '../support/finders.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/waits.dart';

const _brandName = 'Aurora E2E';
const _campaignName = 'Aurora Series E2E';

/// What the spec states for the Series package; the server's own read of the
/// tier is only a cross-check on top.
const _tierName = 'Series Partner';
const _floor = '◎2,500';
const _termDays = 30;

/// The text field whose label reads [label], inside the dialog on top.
Finder _field(String label) =>
    find.widgetWithText(TextField, label, skipOffstage: false).last;

void main() {
  patrolTest(
    'a signed-out visitor starts the Series package, signs in on the way, '
    'registers a brand and opens a campaign under the package',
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
      final register = t.sponsor.brand.register;
      final campaigns = t.sponsor.brand.campaigns;

      // The server's word on the tier must agree with the spec's figures.
      final packages = await whiteGet('/sponsors/packages') as List<Object?>;
      final series = packages.cast<Map<String, Object?>>().singleWhere(
        (p) => p['id'] == 'series',
      );

      expect(series['name'], _tierName, reason: 'the server names the tier');
      expect(
        groupedMoney('${(series['minBudget'] as num).toInt()}'),
        _floor.substring(1),
        reason: 'the server states the Series floor',
      );
      expect(series['periodDays'], _termDays, reason: 'the server states it');

      await runRealApp($, () async {
        logStep('opening /sponsors signed out');
        await openPath($, '/sponsors');

        logStep('starting the Series package');
        await $(E2eKeys.packageStart('series')).waitUntilExists();
        await $.tester.ensureVisible(
          find.byKey(E2eKeys.packageStart('series')).first,
        );
        await $.pump();
        await $(E2eKeys.packageStart('series')).tap();

        logStep('the router sent him to the sign-in page; signing in');
        await $(E2eKeys.signInEmail).enterText(whiteEmail);
        await $(E2eKeys.signInPassword).enterText(password);
        await $(E2eKeys.signInSubmit).tap();

        logStep('back on /brand?package=series: the register dialog opens');
        await waitUntil(
          $,
          () => find
              .descendant(
                of: find.byType(AlertDialog),
                matching: find.text(register.title),
              )
              .evaluate()
              .isNotEmpty,
          () =>
              'the register dialog to open by itself on '
              '/brand?package=series (the package was lost on the way)',
        );

        logStep('registering $_brandName');
        await $.tester.enterText(_field(register.name), _brandName);
        await $.pump();
        await $.tester.tap(goldButton(register.submit));
        await $.pump();

        logStep('the new campaign dialog opens with the Series chip');
        await $(E2eKeys.campaignPackageChip).waitUntilExists();

        final chip = textUnder(E2eKeys.campaignPackageChip);

        expect(chip, contains(_tierName), reason: 'the chip names the tier');
        expect(
          chip,
          contains(_floor),
          reason: 'the chip states the $_floor floor',
        );
        expect(
          chip,
          contains('$_termDays days'),
          reason: 'the chip states the term',
        );

        logStep('creating the campaign $_campaignName');
        await $.tester.enterText(_field(campaigns.name), _campaignName);
        await $.pump();
        await $.tester.tap(goldButton(campaigns.save));
        await $.pump();

        logStep('the campaign page names the package and its term');
        await $(E2eKeys.campaignTerm).waitUntilExists();
        await waitUntil(
          $,
          () => (textUnder(E2eKeys.campaignTerm) ?? '').contains(
            '$_tierName · $_termDays days',
          ),
          () =>
              'the header to read "$_tierName · $_termDays days" (it reads '
              '${textUnder(E2eKeys.campaignTerm)})',
        );
      });
    },
  );
}
