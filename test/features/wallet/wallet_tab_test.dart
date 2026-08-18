import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_tab.dart';

const _networks = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 12,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: 'https://etherscan.io/tx/{tx}',
  ),
];

const _pending = WalletDeposit(
  network: .eth,
  token: .usdt,
  amount: 25,
  amountUsd: 25,
  status: .detected,
  txHash: '0xa3f89e2cdeadbeef',
  confirmations: 3,
);

const _credited = WalletDeposit(
  network: .eth,
  token: .usdt,
  amount: 50,
  amountUsd: 50,
  status: .credited,
  txHash: '0xc91a03fe',
  confirmations: 12,
);

Future<void> _pump(
  WidgetTester tester, {
  List<WalletDeposit> deposits = const [_pending, _credited],
  List<WalletNetworkInfo> networks = _networks,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => networks),
        walletDepositsProvider.overrideWith((ref) async => deposits),
        walletWithdrawalsProvider.overrideWith((ref) async => []),
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 100,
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
          home: const Scaffold(body: WalletTab(userId: 1)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a deposit still confirming shows how far along it is', (
    tester,
  ) async {
    // The count was already on the wire and was being dropped on the floor.
    await _pump(tester);

    expect(find.textContaining('3/12'), findsOneWidget);
  });

  testWidgets('a settled deposit counts nothing, it is simply done', (
    tester,
  ) async {
    await _pump(tester, deposits: const [_credited]);

    expect(find.textContaining('/12'), findsNothing);
    expect(find.text('Credited'), findsOneWidget);
  });

  testWidgets('each transaction links out to the explorer', (tester) async {
    await _pump(tester);

    expect(find.textContaining('View on explorer'), findsNWidgets(2));
  });

  testWidgets('no explorer configured means no link, not a dead one', (
    tester,
  ) async {
    await _pump(
      tester,
      networks: const [
        WalletNetworkInfo(
          network: .eth,
          supportedTokens: [.usdt, .usdc],
          confirmationsRequired: 12,
          withdrawalFeeUsd: 1,
          minWithdrawalUsd: 5,
          dailyWithdrawalLimitUsd: 1000,
          explorerTxUrl: '',
        ),
      ],
    );

    expect(find.textContaining('View on explorer'), findsNothing);
  });
}
