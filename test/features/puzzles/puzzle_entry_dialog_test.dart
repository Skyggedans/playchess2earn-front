import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/dialogs/puzzle_entry_dialog.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _rush = PuzzleModeInfo(
  key: PuzzleMode.rush,
  seats: 1,
  stakes: [5, 10, 20],
  rakeBps: 600,
  isAvailable: true,
  durationSecs: 180,
  targetSolves: 10,
  multiplierBps: 24000,
);

const _duel = PuzzleModeInfo(
  key: PuzzleMode.duel,
  seats: 2,
  stakes: [5, 10, 25],
  rakeBps: 600,
  isAvailable: true,
);

const _race = PuzzleModeInfo(
  key: PuzzleMode.race,
  seats: 6,
  stakes: [5, 10],
  rakeBps: 600,
  isAvailable: true,
);

const _tournament = PuzzleModeInfo(
  key: PuzzleMode.tournament,
  seats: 20,
  stakes: [5, 10],
  rakeBps: 600,
  isAvailable: true,
);

Future<void> _pump(
  WidgetTester tester,
  double availableUsd, {
  PuzzleModeInfo mode = _rush,
  double? initialStake,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) => WalletBalance(
            availableUsd: availableUsd,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: PuzzleEntryDialog(mode: mode, initialStake: initialStake),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// The colour a stake chip paints its label in — the kit's primary when it is
/// the selected one, its dim ink otherwise.
Color? chipLabelColor(WidgetTester tester, String label) {
  final chip = find.ancestor(
    of: find.text(label),
    matching: find.byType(AppFilterChip),
  );

  return tester
      .widget<Text>(find.descendant(of: chip, matching: find.byType(Text)))
      .style
      ?.color;
}

void main() {
  testWidgets('only the stakes the server published are offered', (
    tester,
  ) async {
    await _pump(tester, 100);

    expect(find.text('5'), findsOneWidget);
    expect(find.text('10'), findsWidgets);
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('the summary shows the payout net of rake, not the gross', (
    tester,
  ) async {
    // 10 x 2.4 = 24 gross, less the 6% rake the server will actually take.
    await _pump(tester, 100);

    expect(find.text('22.56'), findsOneWidget);
  });

  testWidgets('picking a different stake recomputes the payout', (
    tester,
  ) async {
    await _pump(tester, 100);

    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();

    expect(find.text('45.12'), findsOneWidget);
  });

  testWidgets('an underfunded player is sent to add funds, not to a refusal', (
    tester,
  ) async {
    await _pump(tester, 2);

    expect(find.textContaining('Not enough balance'), findsOneWidget);
    expect(find.text('Add funds'), findsOneWidget);
    expect(find.textContaining('Start run'), findsNothing);
  });

  testWidgets('the escrow disclaimer names the amount being held', (
    tester,
  ) async {
    await _pump(tester, 100);

    expect(find.textContaining('held in escrow'), findsOneWidget);
  });

  testWidgets('a seat\'s stake arrives preselected when it is one on offer', (
    tester,
  ) async {
    await _pump(tester, 100, mode: _duel, initialStake: 25);

    final context = tester.element(find.byType(PuzzleEntryDialog));
    final ui = UiKitTheme.of(context);

    expect(chipLabelColor(tester, '25'), ui.primary);
    expect(chipLabelColor(tester, '10'), ui.inkDim);
    expect(find.text('Find opponent · 25'), findsOneWidget);
  });

  testWidgets('a stake the server did not publish falls back to the default', (
    tester,
  ) async {
    await _pump(tester, 100, mode: _duel, initialStake: 7);

    final context = tester.element(find.byType(PuzzleEntryDialog));
    final ui = UiKitTheme.of(context);

    expect(chipLabelColor(tester, '10'), ui.primary);
    expect(find.text('Find opponent · 10'), findsOneWidget);
  });

  testWidgets('the dialog says what the arena is before what it costs', (
    tester,
  ) async {
    await _pump(tester, 100);

    expect(find.text('Rush Bet'), findsOneWidget);
    expect(
      find.text(
        'Solve against the clock. Three misses end the run. Reach the target '
        'to win the multiplier.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.local_fire_department_outlined), findsOneWidget);
  });

  testWidgets('the fair-play promise sits under the call to action', (
    tester,
  ) async {
    await _pump(tester, 100);

    expect(
      find.text('Fair-play protected · escrowed stake · instant payout'),
      findsOneWidget,
    );
  });

  testWidgets('a rush payout states the multiple it pays', (tester) async {
    // 22.56 back on 10 in: the multiple beside it is read off the same net
    // figure, so the two can never disagree.
    await _pump(tester, 100);

    expect(find.text(' · 2.3×'), findsOneWidget);
  });

  testWidgets('a duel has no multiple to state', (tester) async {
    await _pump(tester, 100, mode: _duel);

    expect(find.textContaining('×'), findsNothing);
  });

  testWidgets('the call to action says what it does in each arena', (
    tester,
  ) async {
    await _pump(tester, 100);

    expect(find.text('Start run · 10'), findsOneWidget);

    await _pump(tester, 100, mode: _race);

    expect(find.text('Join race · 10'), findsOneWidget);

    await _pump(tester, 100, mode: _tournament);

    expect(find.text('Enter tournament · 10'), findsOneWidget);
  });
}
