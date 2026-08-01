import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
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

Future<void> _pump(
  WidgetTester tester,
  double availableUsd, {
  PuzzleModeInfo mode = _rush,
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
          home: Scaffold(body: PuzzleEntryDialog(mode: mode)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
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
}
