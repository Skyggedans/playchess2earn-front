import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/dialogs/wallet_withdraw_dialog.dart';

const _networks = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 3,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
  ),
];

const _balance = WalletBalance(
  availableUsd: 482.5,
  pendingUsd: 0,
  currency: 'USD',
);

const _quote = WalletWithdrawalQuote(
  network: .eth,
  areWithdrawalsEnabled: true,
  feeUsd: 1,
  minAmountUsd: 5,
  dailyLimitUsd: 1000,
  dailyRemainingUsd: 250,
  availableUsd: 482.5,
  // The lower of the balance and what is left of today's limit.
  maxAmountUsd: 250,
  isValid: true,
);

Future<void> _pump(
  WidgetTester tester, {
  WalletWithdrawalQuote quote = _quote,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _networks),
        walletBalanceProvider.overrideWith((ref) async => _balance),
        walletWithdrawalQuoteProvider(
          WalletNetwork.eth,
        ).overrideWith((ref) async => quote),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: WalletWithdrawDialog(availableUsd: 482.5)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> _enterAmount(WidgetTester tester, String amount) async {
  await tester.enterText(find.byType(TextField).last, amount);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the network fee is subtracted from what will be received', (
    tester,
  ) async {
    // The whole point of the screen: the number under "You'll receive" is not
    // the number that was typed.
    await _pump(tester);
    await _enterAmount(tester, '50');

    expect(find.text(r'$50.00'), findsOneWidget);
    expect(find.text(r'− $1.00'), findsOneWidget);
    expect(find.text(r'$49.00'), findsOneWidget);
  });

  testWidgets('the button names the amount that will actually arrive', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '50');

    expect(find.text(r'Withdraw $49.00'), findsOneWidget);
  });

  testWidgets('nothing is receivable while the amount is under the fee', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '0.50');

    // Never a negative: there is simply nothing to send.
    expect(find.text(r'$0.00'), findsOneWidget);
  });

  testWidgets('max fills in the lower of the balance and the daily limit', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text('Max'));
    await tester.pumpAndSettle();

    // The balance is $482.50, but only $250 of today's limit is left.
    expect(find.text(r'$250.00'), findsWidgets);
  });

  testWidgets('an amount below the minimum cannot be submitted', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '3');

    // A disabled action renders dimmed; the minimum is called out in red.
    final dimmed = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text(r'Withdraw $2.00'),
            matching: find.byType(Opacity),
          )
          .first,
    );

    expect(dimmed.opacity, lessThan(1));
    expect(find.text(r'Minimum withdrawal $5.00'), findsOneWidget);
  });

  testWidgets('asking for more than the balance says so', (tester) async {
    await _pump(tester);
    await _enterAmount(tester, '900');

    expect(
      find.text("That's more than your available balance."),
      findsOneWidget,
    );
  });

  testWidgets('asking past the daily limit says how much is left', (
    tester,
  ) async {
    await _pump(tester);
    await _enterAmount(tester, '300');

    expect(find.textContaining(r'$250.00 left today'), findsOneWidget);
  });

  testWidgets('a switched-off withdrawal service is stated, not hidden', (
    tester,
  ) async {
    await _pump(tester, quote: _quote.copyWith(areWithdrawalsEnabled: false));
    await _enterAmount(tester, '50');

    expect(
      find.text('Withdrawals are temporarily unavailable.'),
      findsOneWidget,
    );
  });
}
