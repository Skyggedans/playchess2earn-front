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
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/fairplay.dart' show openPath;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/sponsor.dart';
import '../support/waits.dart';

const _brandName = 'Aurora E2E';
const _campaignName = 'Aurora Series E2E';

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

/// The text field whose label reads [label], inside the dialog on top.
Finder _field(String label) =>
    find.widgetWithText(TextField, label, skipOffstage: false).last;

/// [amount] grouped by thousands, the way the app writes money.
String _grouped(num amount) => amount.toInt().toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);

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

      // The floor the server states for the tier, read as the app reads it.
      final packages = await whiteGet('/sponsors/packages') as List<Object?>;
      final series = packages.cast<Map<String, Object?>>().singleWhere(
        (p) => p['id'] == 'series',
      );
      final floor = series['minBudget'] as num;
      final days = series['periodDays'] as num;
      final tierName = series['name'] as String;

      expect(floor, greaterThan(0), reason: 'Series has no floor');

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
          () => find.byType(AlertDialog).evaluate().isNotEmpty,
          () =>
              'the register dialog to open by itself on '
              '/brand?package=series (the package was lost on the way)',
        );

        logStep('registering $_brandName');
        await $.tester.enterText(_field(register.name), _brandName);
        await $.pump();
        await $.tester.tap(_goldButton(register.submit));
        await $.pump();

        logStep('the new campaign dialog opens with the Series chip');
        await $(E2eKeys.campaignPackageChip).waitUntilExists();

        final chip = _textUnder(E2eKeys.campaignPackageChip);

        expect(chip, contains(tierName), reason: 'the chip names the tier');
        expect(
          chip,
          contains('◎${_grouped(floor)}'),
          reason: 'the chip states the ◎${_grouped(floor)} floor',
        );
        expect(
          chip,
          contains('$days days'),
          reason: 'the chip states the term',
        );

        logStep('creating the campaign $_campaignName');
        await $.tester.enterText(_field(campaigns.name), _campaignName);
        await $.pump();
        await $.tester.tap(_goldButton(campaigns.save));
        await $.pump();

        logStep('the campaign page names the package and its term');
        await $(E2eKeys.campaignTerm).waitUntilExists();
        await waitUntil(
          $,
          () => (_textUnder(E2eKeys.campaignTerm) ?? '').contains(
            '$tierName · $days days',
          ),
          () =>
              'the header to read "$tierName · $days days" (it reads '
              '${_textUnder(E2eKeys.campaignTerm)})',
        );
      });
    },
  );
}
