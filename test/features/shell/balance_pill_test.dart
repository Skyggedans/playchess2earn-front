import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

const _staked = WalletBalance(
  availableUsd: 42.5,
  pendingUsd: 5,
  escrowUsd: 5,
  escrowStakeCount: 1,
  currency: 'USD',
);

const _clear = WalletBalance(
  availableUsd: 42.5,
  pendingUsd: 0,
  currency: 'USD',
);

Future<void> _pump(WidgetTester tester, {WalletBalance? balance}) async {
  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (balance != null)
          walletBalanceProvider.overrideWith((ref) async => balance),
        walletWithdrawalsProvider.overrideWith((ref) async => []),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: Align(alignment: .topRight, child: BalancePill()),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('the pill shows what can be spent right now', (tester) async {
    await _pump(tester, balance: _staked);

    expect(find.text('42.50'), findsOneWidget);
  });

  testWidgets('money staked in a game is called out on the pill itself', (
    tester,
  ) async {
    // A player who cannot cover a stake should see that their money is in a
    // game rather than missing.
    await _pump(tester, balance: _staked);

    expect(find.text('5.00'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });

  testWidgets('nothing staked means no badge at all', (tester) async {
    await _pump(tester, balance: _clear);

    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  testWidgets('tapping anywhere on the pill opens the popover', (tester) async {
    // The pill is the wallet's front door: one tap answers "how much do I
    // have" as well as "let me top up".
    await _pump(tester, balance: _staked);

    expect(find.byType(BalancePopover), findsNothing);

    await tester.tap(find.text('42.50'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(BalancePopover), findsOneWidget);
    expect(find.text('Add funds'), findsOneWidget);
    expect(find.text('Withdraw'), findsOneWidget);
  });

  testWidgets('a balance that has not arrived yet reads as a dash', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('—'), findsOneWidget);
  });
}
