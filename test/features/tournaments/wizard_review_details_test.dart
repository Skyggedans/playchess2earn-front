import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';
import 'package:url_launcher/link.dart';

import '../../support/pump_at.dart';
import '../sponsor/sponsor_fakes.dart';

/// The review step is the last thing an organizer reads before money moves,
/// so it says everything the earlier steps decided (tour-create.jsx): the
/// recording mode with the calls, a club-only field, and the entry fee a paid
/// event charges beside the pool it forecasts.
void main() {
  late ProviderContainer container;

  TournamentCreateController controller() =>
      container.read(tournamentCreateControllerProvider.notifier);

  Future<void> pump(WidgetTester tester, Widget step) async {
    container = ProviderContainer(
      overrides: [
        tournamentConfigProvider.overrideWith(
          (ref) async => const TournamentConfig(
            isPaidEnabled: true,
            rakeBps: 1000,
            splitBps: [5000, 3000, 2000],
            minEntryFee: 1,
            maxEntryFee: 1000,
            maxPrizeFund: 100000,
            minDurationMins: 15,
            maxDurationMins: 240,
            minPlayers: 2,
            maxPlayers: 400,
            ratingMin: 800,
            ratingMax: 2800,
            reputationLevels: [0, 50, 80],
          ),
        ),
        myBrandsProvider.overrideWith((ref) async => [brandSummaryFixture()]),
      ],
    );

    addTearDown(container.dispose);

    await pumpAtWidth(
      tester,
      900,
      SingleChildScrollView(child: step),
      height: 2400,
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
    );

    await tester.pumpAndSettle();
  }

  group('the review step', () {
    testWidgets('says how games are recorded beside the calls', (tester) async {
      await pump(tester, const WizardReviewStep());

      controller().setRecordingMode(.full);
      await tester.pump();

      expect(find.textContaining('Rec full'), findsOneWidget);

      controller().setRecordingMode(.optional);
      await tester.pump();

      expect(find.textContaining('Rec optional'), findsOneWidget);

      controller().setRecordingMode(.off);
      await tester.pump();

      expect(find.textContaining('Rec off'), findsOneWidget);
    });

    testWidgets('marks a field open to the club only', (tester) async {
      await pump(tester, const WizardReviewStep());

      expect(find.textContaining('club only'), findsNothing);

      controller().setClubOnly(isClubOnly: true);
      await tester.pump();

      expect(find.textContaining('club only'), findsOneWidget);
    });

    testWidgets('puts the entry fee beside the pool forecast', (tester) async {
      await pump(tester, const WizardReviewStep());

      controller()
        ..setPrizeModel(.paidEntry)
        ..setMaxPlayers(10)
        ..setEntryFee(25);
      await tester.pump();

      // 25 × 10 players less the 10% rake.
      expect(find.text('Paid entry 25 · projected pool 225'), findsOneWidget);
    });
  });

  testWidgets('the sponsorship note links to the brand page it creates', (
    tester,
  ) async {
    await pump(tester, const WizardSponsorStep());

    await tester.tap(find.byType(MiniSwitch));
    await tester.pumpAndSettle();

    final label = find.text('Preview the sponsor page →');

    expect(label, findsOneWidget);

    final link = tester.widget<Link>(
      find.ancestor(of: label, matching: find.byType(Link)),
    );

    expect(link.uri, Uri.parse('/sponsor/nordwing'));
    expect(link.target, LinkTarget.blank);
  });
}
