import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/campaign_checks_block.dart';

/// The five gates on the campaign page: what each said and why, in the order a
/// campaign meets them.
///
/// The server owns the rule and sends a code; the client owns the sentence. A
/// code this build does not know is left out, because a guessed sentence about
/// a gate is worse than a gate missing from a list of five.
void main() {
  testWidgets('five rows come in gate order with their verdicts', (
    tester,
  ) async {
    await _pump(
      tester,
      _campaign([
        _check(1, .pass, .categoryAllowed),
        _check(2, .pass, .eventClassOk),
        _check(3, .pass, .integrityOk),
        _check(4, .warn, .winnersOptIn),
        _check(5, .block, .noBillingMember),
      ]),
    );

    expect(find.byKey(E2eKeys.campaignChecks), findsOneWidget);

    for (final gate in [1, 2, 3, 4, 5]) {
      expect(find.byKey(E2eKeys.campaignCheck(gate)), findsOneWidget);
    }

    final tops = [1, 2, 3, 4, 5]
        .map(
          (gate) =>
              tester.getTopLeft(find.byKey(E2eKeys.campaignCheck(gate))).dy,
        )
        .toList();

    expect(tops, [...tops]..sort());
    expect(tops.toSet(), hasLength(5));
    expect(find.text('Pass'), findsNWidgets(3));
    expect(find.text('Warning'), findsOneWidget);
    expect(find.text('Blocked'), findsOneWidget);
  });

  testWidgets('rows follow the gate number, not the order they arrived in', (
    tester,
  ) async {
    await _pump(
      tester,
      _campaign([
        _check(5, .pass, .escrowCovered),
        _check(1, .pass, .categoryAllowed),
      ]),
    );

    expect(
      tester.getTopLeft(find.byKey(E2eKeys.campaignCheck(1))).dy,
      lessThan(tester.getTopLeft(find.byKey(E2eKeys.campaignCheck(5))).dy),
    );
  });

  group('every code has its sentence', () {
    const sentences = <(CampaignCheckStatus, CampaignCheckCode, String)>[
      (.pass, .categoryAllowed, 'Carried at every event.'),
      (.warn, .categoryRestricted, 'Verified by hand; not for youth events.'),
      (.block, .categoryBlocked, "We don't carry this category."),
      (.pass, .eventClassOk, 'No youth event clashes with money missions.'),
      (
        .block,
        .youthMoneyMission,
        "A youth event can't run money missions. Remove the money missions or "
            'the youth event.',
      ),
      (
        .block,
        .youthCategory,
        'Youth events take only brands we carry for all ages.',
      ),
      (.pass, .integrityOk, 'No mission pays for moves or results.'),
      (
        .warn,
        .winnersOptIn,
        'Winners must opt in before the brand names them.',
      ),
      (
        .pass,
        .escrowCovered,
        "The billing member's balance covers the fee and the mission budget.",
      ),
      (
        .warn,
        .boostsNotCovered,
        'Fee and missions are covered; prize boosts go into escrow event by '
            'event, as you create each one.',
      ),
      (.warn, .moneyOff, 'Brand money is switched off; nothing is held.'),
      (
        .block,
        .feeNotCovered,
        "The billing member's balance doesn't cover the fee and the mission "
            'budget. Add funds or pick another billing member.',
      ),
      (
        .block,
        .noBillingMember,
        'Nobody is set to be billed. Pick a billing member in Team.',
      ),
    ];

    for (final (status, code, sentence) in sentences) {
      testWidgets('$code reads "$sentence"', (tester) async {
        await _pump(tester, _campaign([_check(1, status, code)]));

        expect(find.text(sentence), findsOneWidget);
      });
    }
  });

  group('the escrow sentence follows the campaign', () {
    testWidgets('a live campaign has held it since launch', (tester) async {
      await _pump(
        tester,
        _campaign([_check(5, .pass, .escrowHeld)], status: .live),
      );

      expect(find.text('Held in escrow since launch.'), findsOneWidget);
    });

    for (final status in [
      SponsorCampaignStatus.completed,
      SponsorCampaignStatus.cancelled,
    ]) {
      testWidgets('a $status campaign has settled it', (tester) async {
        await _pump(
          tester,
          _campaign([_check(5, .pass, .escrowHeld)], status: status),
        );

        expect(find.text('Settled when the campaign closed.'), findsOneWidget);
        expect(find.text('Held in escrow since launch.'), findsNothing);
      });
    }
  });

  testWidgets('a code this build does not know is left out', (tester) async {
    await _pump(
      tester,
      _campaign([
        _check(1, .pass, .categoryAllowed),
        _check(2, .pass, .unknown),
      ]),
    );

    expect(find.byKey(E2eKeys.campaignCheck(1)), findsOneWidget);
    expect(find.byKey(E2eKeys.campaignCheck(2)), findsNothing);
  });

  testWidgets('with no checks, as on a list read, nothing is drawn', (
    tester,
  ) async {
    await _pump(tester, _campaign(const []));

    expect(find.byKey(E2eKeys.campaignChecks), findsNothing);
  });
}

CampaignCheck _check(
  int gate,
  CampaignCheckStatus status,
  CampaignCheckCode code,
) => CampaignCheck(gate: gate, status: status, code: code);

SponsorCampaign _campaign(
  List<CampaignCheck> checks, {
  SponsorCampaignStatus status = .draft,
}) => SponsorCampaign(id: 7, name: 'Spring', status: status, checks: checks);

Future<void> _pump(WidgetTester tester, SponsorCampaign campaign) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: CampaignChecksBlock(campaign: campaign),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}
