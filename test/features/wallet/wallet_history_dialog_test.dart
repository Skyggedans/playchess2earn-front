import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

const _networks = [
  WalletNetworkInfo(
    network: .trx,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 19,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: 'https://tronscan.org/#/transaction/{tx}',
  ),
];

final _now = DateTime.now();

WalletDeposit _deposit({required int daysAgo, double amount = 50}) =>
    WalletDeposit(
      network: .trx,
      token: .usdt,
      amount: amount,
      amountUsd: amount,
      status: .credited,
      txHash: 'a3f8c0ffee9e2c',
      confirmations: 19,
      createdAt: _now.subtract(Duration(days: daysAgo)),
    );

WalletWithdrawal _withdrawal({required int id, required int daysAgo}) =>
    WalletWithdrawal(
      id: id,
      network: .trx,
      token: .usdt,
      toAddress: 'TQrY8mSomeDestinationAddress0000',
      amount: 49,
      feeUsd: 1,
      totalChargeUsd: 49,
      netAmount: 48,
      feeMode: .deducted,
      status: .processing,
      createdAt: _now.subtract(Duration(days: daysAgo)),
    );

Future<void> _pump(
  WidgetTester tester, {
  List<WalletDeposit> deposits = const [],
  List<WalletWithdrawal> withdrawals = const [],
  bool isFailing = false,
  double width = 1200,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _networks),
        walletDepositsProvider.overrideWith(
          (ref) async => isFailing ? throw Exception('offline') : deposits,
        ),
        walletWithdrawalsProvider.overrideWith((ref) async => withdrawals),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: WalletHistoryDialog()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the history modal is the wide card the mockup draws, with the '
      'title, the 30-day window and both money actions', (tester) async {
    await _pump(tester, deposits: [_deposit(daysAgo: 1)]);

    final card = tester.getSize(find.byKey(E2eKeys.walletHistoryDialog));

    // `.dep-card.wide` is 780 wide less its padding; the narrow deposit card
    // (460) would fold the six columns into tiles.
    expect(card.width, greaterThan(600));
    expect(card.width, lessThanOrEqualTo(780));
    expect(find.text('Wallet history'), findsOneWidget);
    expect(
      find.text('Deposits and withdrawals · last 30 days'),
      findsOneWidget,
    );

    for (final label in ['Withdraw', 'Add funds']) {
      final button = tester.getSize(find.text(label));

      expect(button.height, greaterThan(0));
      expect(button.width, greaterThan(0));
    }
  });

  testWidgets('deposits and withdrawals share one table, newest first, with '
      'a Type column', (tester) async {
    await _pump(
      tester,
      deposits: [_deposit(daysAgo: 3)],
      withdrawals: [_withdrawal(id: 4, daysAgo: 1)],
    );

    for (final column in ['Date', 'Type', 'Network', 'Amount', 'Status']) {
      expect(find.text(column), findsOneWidget);
    }

    final withdrawalRow = find.byKey(E2eKeys.walletHistoryWithdrawal(4));
    final depositLabel = find.text('Deposit');

    expect(withdrawalRow, findsOneWidget);
    expect(depositLabel, findsOneWidget);
    expect(
      find.descendant(of: withdrawalRow, matching: find.text('Withdrawal')),
      findsOneWidget,
    );
    expect(find.text('+\$50.00'), findsOneWidget);
    expect(find.text('−\$49.00'), findsOneWidget);
    // Newest first: yesterday's withdrawal sits above the deposit of three
    // days ago.
    expect(
      tester.getTopLeft(withdrawalRow).dy,
      lessThan(tester.getTopLeft(depositLabel).dy),
    );
  });

  testWidgets('the chips narrow the table to one kind of movement', (
    tester,
  ) async {
    await _pump(
      tester,
      deposits: [_deposit(daysAgo: 3)],
      withdrawals: [_withdrawal(id: 4, daysAgo: 1)],
    );

    await tester.tap(find.text('Deposits'));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.walletHistoryWithdrawal(4)), findsNothing);
    expect(find.text('+\$50.00'), findsOneWidget);

    await tester.tap(find.text('Withdrawals'));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.walletHistoryWithdrawal(4)), findsOneWidget);
    expect(find.text('+\$50.00'), findsNothing);
  });

  testWidgets('a movement older than 30 days is left to the full record, and '
      'the modal says where it is', (tester) async {
    await _pump(
      tester,
      deposits: [_deposit(daysAgo: 2), _deposit(daysAgo: 45, amount: 120)],
    );

    expect(find.text('+\$50.00'), findsOneWidget);
    expect(find.text('+\$120.00'), findsNothing);
    expect(
      find.textContaining('Older movements — Profile → Wallet'),
      findsOneWidget,
    );
  });

  testWidgets('nothing in the window is said, not drawn as a blank table', (
    tester,
  ) async {
    await _pump(tester);

    final empty = find.text('No deposits or withdrawals in the last 30 days');

    expect(empty, findsOneWidget);
    expect(tester.getSize(empty).height, greaterThan(0));
    expect(find.text('Type'), findsNothing);
    expect(find.textContaining('Older movements'), findsNothing);
  });

  testWidgets('a history that fails to load says so, not that it is empty', (
    tester,
  ) async {
    await _pump(tester, isFailing: true);

    expect(
      find.text("Couldn't load your deposits and withdrawals. Try again."),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.text('No deposits or withdrawals in the last 30 days'),
      findsNothing,
    );
  });

  testWidgets('a phone keeps the rows as tiles', (tester) async {
    await _pump(
      tester,
      width: 400,
      deposits: [_deposit(daysAgo: 1)],
      withdrawals: [_withdrawal(id: 4, daysAgo: 2)],
    );

    final card = tester.getSize(find.byKey(E2eKeys.walletHistoryDialog));

    expect(card.width, lessThanOrEqualTo(400));
    expect(find.text('Network'), findsNothing);
    expect(find.byKey(E2eKeys.walletHistoryWithdrawal(4)), findsOneWidget);
    expect(find.text('Deposit'), findsOneWidget);
  });
}
