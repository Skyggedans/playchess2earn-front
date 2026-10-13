import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/geo/application/geo_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';

import '../../support/pump_at.dart';

/// The prizes step says the server's money bounds before they are typed —
/// the fee's floor and ceiling under the field, the fund's cap when the
/// deposit runs past it — instead of letting `create` refuse them after.
void main() {
  late ProviderContainer container;

  TournamentCreateController controller() =>
      container.read(tournamentCreateControllerProvider.notifier);

  const config = TournamentConfig(
    isPaidEnabled: true,
    rakeBps: 1200,
    splitBps: [5000, 3000, 2000],
    minEntryFee: 2,
    maxEntryFee: 250,
    maxPrizeFund: 1000,
    minDurationMins: 10,
    maxDurationMins: 480,
    minPlayers: 2,
    maxPlayers: 1000,
    ratingMin: 600,
    ratingMax: 2800,
    reputationLevels: [0, 50, 80],
  );

  Future<void> pump(WidgetTester tester) async {
    container = ProviderContainer(
      overrides: [
        tournamentConfigProvider.overrideWith((ref) async => config),
        isRealMoneyAllowedProvider.overrideWith((ref) => true),
      ],
    );

    addTearDown(container.dispose);

    await pumpAtWidth(
      tester,
      900,
      const SingleChildScrollView(child: WizardPrizesStep()),
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
    );
  }

  testWidgets('the entry fee names its floor and ceiling', (tester) async {
    await pump(tester);

    controller().setPrizeModel(.paidEntry);
    await tester.pumpAndSettle();

    expect(find.text('Between 2 and 250 per player.'), findsOneWidget);
  });

  testWidgets('a fund past the cap is told so, and only then', (tester) async {
    await pump(tester);

    controller()
      ..setPrizeModel(.funded)
      ..setPrizeFundPlace(0, 600);
    await tester.pumpAndSettle();

    expect(find.text('A prize fund can be at most 1,000.'), findsNothing);

    controller().setPrizeFundPlace(1, 500);
    await tester.pumpAndSettle();

    expect(find.text('A prize fund can be at most 1,000.'), findsOneWidget);
  });
}
