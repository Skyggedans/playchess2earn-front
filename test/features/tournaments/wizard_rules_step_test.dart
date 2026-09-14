import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';

import '../../support/pump_at.dart';

/// The rules step's bounds are the server's, read from the config, not the
/// form's own numbers: a duration, a field size, a rating window or a
/// reputation level the server would refuse is not offered.
void main() {
  late ProviderContainer container;

  TournamentDraft draft() => container.read(tournamentCreateControllerProvider);

  Future<void> pump(WidgetTester tester, {TournamentConfig? config}) async {
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        if (config != null)
          tournamentConfigProvider.overrideWith((ref) async => config),
      ],
    );

    addTearDown(container.dispose);

    await pumpAtWidth(
      tester,
      900,
      const SingleChildScrollView(child: WizardRulesStep()),
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
    );
  }

  /// A window narrower than the default on every axis, so each bound shows.
  const tight = TournamentConfig(
    isPaidEnabled: true,
    rakeBps: 1200,
    splitBps: [5000, 3000, 2000],
    minEntryFee: 1,
    maxEntryFee: 500,
    maxPrizeFund: 100000,
    minDurationMins: 15,
    maxDurationMins: 240,
    minPlayers: 4,
    maxPlayers: 64,
    ratingMin: 800,
    ratingMax: 2600,
    reputationLevels: [0, 40, 90],
  );

  testWidgets('the reputation chips are the config\'s ladder', (tester) async {
    await pump(tester, config: tight);

    expect(find.widgetWithText(AppFilterChip, '40+'), findsOneWidget);
    expect(find.widgetWithText(AppFilterChip, '90+'), findsOneWidget);
    expect(find.widgetWithText(AppFilterChip, '50+'), findsNothing);

    await tester.tap(find.widgetWithText(AppFilterChip, '90+'));
    await tester.pump();

    expect(draft().minReputation, 90);
  });

  testWidgets('the rating window is the config\'s, ticks and all', (
    tester,
  ) async {
    await pump(tester, config: tight);

    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));

    expect(slider.min, 800);
    expect(slider.max, 2600);
    // Every 600 from the floor, then the ceiling.
    expect(find.text('800'), findsOneWidget);
    expect(find.text('1400'), findsOneWidget);
    expect(find.text('2000'), findsOneWidget);
    expect(find.text('2600'), findsOneWidget);
    expect(find.text('600'), findsNothing);
    expect(find.text('2800'), findsNothing);
  });

  testWidgets('a duration or a field past the config\'s bound is clamped', (
    tester,
  ) async {
    await pump(tester, config: tight);

    final fields = find.byType(TextFormField);

    // Duration first, then max players — the row's order.
    await tester.enterText(fields.at(0), '999');
    await tester.pump();

    expect(draft().durationMins, 240);

    await tester.enterText(fields.at(1), '500');
    await tester.pump();

    expect(draft().maxPlayers, 64);
  });

  testWidgets(
    'before the config answers, the form draws the server\'s defaults',
    (tester) async {
      await pump(tester);

      final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));

      expect(slider.min, 600);
      expect(slider.max, 2800);
      expect(find.widgetWithText(AppFilterChip, '50+'), findsOneWidget);
      expect(find.widgetWithText(AppFilterChip, '80+'), findsOneWidget);
    },
  );
}
