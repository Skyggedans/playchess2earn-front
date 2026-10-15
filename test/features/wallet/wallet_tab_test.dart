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

const _rejected = WalletWithdrawal(
  id: 7,
  network: .eth,
  token: .usdt,
  toAddress: '0x00c0ffee',
  amount: 40,
  feeUsd: 1,
  totalChargeUsd: 41,
  netAmount: 39,
  feeMode: .added,
  status: .rejected,
  rejectionReason: 'Destination address is on a sanctions list',
);

const _cancelled = WalletWithdrawal(
  id: 9,
  network: .eth,
  token: .usdt,
  toAddress: '0x00c0ffee',
  amount: 40,
  feeUsd: 1,
  totalChargeUsd: 41,
  netAmount: 39,
  feeMode: .added,
  status: .cancelled,
);

const _awaitingKyc = WalletWithdrawal(
  id: 10,
  network: .eth,
  token: .usdt,
  toAddress: '0x00c0ffee',
  amount: 40,
  feeUsd: 1,
  totalChargeUsd: 41,
  netAmount: 39,
  feeMode: .added,
  status: .awaitingKyc,
);

Future<void> _pump(
  WidgetTester tester, {
  List<WalletDeposit> deposits = const [_pending, _credited],
  List<WalletWithdrawal> withdrawals = const [],
  List<WalletNetworkInfo> networks = _networks,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => networks),
        walletDepositsProvider.overrideWith((ref) async => deposits),
        walletWithdrawalsProvider.overrideWith((ref) async => withdrawals),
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

  testWidgets('a refused withdrawal says why, not just that it failed', (
    tester,
  ) async {
    // The reason was on the wire and rendered nowhere, so the row read as
    // money disappearing without explanation.
    await _pump(tester, deposits: const [], withdrawals: const [_rejected]);

    expect(find.text('Rejected'), findsOneWidget);
    expect(
      find.text('Destination address is on a sanctions list'),
      findsOneWidget,
    );
  });

  testWidgets('a withdrawal with nothing to explain shows no note', (
    tester,
  ) async {
    await _pump(
      tester,
      deposits: const [],
      withdrawals: const [
        WalletWithdrawal(
          id: 8,
          network: .eth,
          token: .usdt,
          toAddress: '0x00c0ffee',
          amount: 40,
          feeUsd: 1,
          totalChargeUsd: 41,
          netAmount: 39,
          feeMode: .added,
          status: .completed,
        ),
      ],
    );

    expect(find.text('Completed'), findsOneWidget);
    expect(find.textContaining('sanctions'), findsNothing);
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

  testWidgets('a cancelled withdrawal reads Cancelled by you', (tester) async {
    await _pump(tester, deposits: const [], withdrawals: const [_cancelled]);

    expect(find.text('Cancelled by you'), findsOneWidget);
  });

  testWidgets('a withdrawal waiting for verification says so', (tester) async {
    await _pump(tester, deposits: const [], withdrawals: const [_awaitingKyc]);

    expect(find.text('Waiting for verification'), findsOneWidget);
  });
}
