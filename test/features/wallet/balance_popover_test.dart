import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

const _held = WalletBalance(
  availableUsd: 42.5,
  pendingUsd: 54,
  escrowUsd: 5,
  escrowStakeCount: 1,
  pendingWithdrawalUsd: 49,
  pendingWithdrawalCount: 1,
  currency: 'USD',
);

const _clear = WalletBalance(
  availableUsd: 42.5,
  pendingUsd: 0,
  currency: 'USD',
);

const _inFlight = WalletWithdrawal(
  id: 12,
  network: .trx,
  token: .usdt,
  toAddress: 'TQrY8mSomeDestinationAddress0000',
  amount: 49,
  feeUsd: 1,
  totalChargeUsd: 49,
  netAmount: 48,
  feeMode: .deducted,
  status: .processing,
);

const _waiting = WalletWithdrawal(
  id: 13,
  network: .trx,
  token: .usdt,
  toAddress: 'TQrY8mSomeDestinationAddress0000',
  amount: 49,
  feeUsd: 1,
  totalChargeUsd: 49,
  netAmount: 48,
  feeMode: .deducted,
  status: .awaitingKyc,
);

const _done = WalletWithdrawal(
  id: 11,
  network: .trx,
  token: .usdt,
  toAddress: 'TQrY8mSomeDestinationAddress0000',
  amount: 20,
  feeUsd: 1,
  totalChargeUsd: 20,
  netAmount: 19,
  feeMode: .deducted,
  status: .completed,
);

Future<void> _pump(
  WidgetTester tester, {
  WalletBalance balance = _held,
  List<WalletWithdrawal> withdrawals = const [_inFlight],
}) async {
  await tester.binding.setSurfaceSize(const Size(600, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith((ref) async => balance),
        walletWithdrawalsProvider.overrideWith((ref) async => withdrawals),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: BalancePopover(onDismiss: () {})),
        ),
      ),
    ),
  );

  // Not pumpAndSettle: the in-flight row's dot pulses forever, so settling is
  // something this tree never does. Two frames are enough for the overridden
  // providers to resolve.
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('it names all three places the money can be', (tester) async {
    // The whole reason the popover exists: "held" on its own says the money is
    // gone without saying where.
    await _pump(tester);

    expect(find.text('AVAILABLE'), findsOneWidget);
    expect(find.text(r'$42.50'), findsOneWidget);
    expect(find.text('IN ESCROW'), findsOneWidget);
    expect(find.text(r'$5.00'), findsOneWidget);
    expect(find.text('PENDING WITHDRAWAL'), findsOneWidget);
    expect(find.text(r'$49.00'), findsWidgets);
  });

  testWidgets('a bucket says how many things are holding it', (tester) async {
    await _pump(tester);

    expect(find.text('staked in 1 game in progress'), findsOneWidget);
    expect(find.text('1 request processing'), findsOneWidget);
  });

  testWidgets('an empty bucket carries no count at all', (tester) async {
    // "staked in 0 active games" beside $0.00 is noise, not information.
    await _pump(tester, balance: _clear, withdrawals: const []);

    expect(find.textContaining('staked in'), findsNothing);
    expect(find.textContaining('processing'), findsNothing);
    expect(find.text(r'$0.00'), findsWidgets);
  });

  testWidgets('both money actions are one tap away', (tester) async {
    await _pump(tester);

    expect(find.text('Add funds'), findsOneWidget);
    expect(find.text('Withdraw'), findsOneWidget);
  });

  testWidgets('a request already moving is called out with its status', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(r'Withdrawal $49.00 — processing'), findsOneWidget);
  });

  testWidgets('a finished withdrawal is history, not a live row', (
    tester,
  ) async {
    await _pump(tester, balance: _clear, withdrawals: const [_done]);

    expect(find.textContaining('Withdrawal \$'), findsNothing);
  });

  testWidgets('it points at the full ledger without being one', (tester) async {
    await _pump(tester);

    expect(find.textContaining('Full history'), findsOneWidget);
  });

  testWidgets(
    'a withdrawal waiting for verification is in flight and says so',
    (tester) async {
      await _pump(tester, withdrawals: const [_waiting]);

      expect(
        find.text(r'Withdrawal $49.00 — waiting for verification'),
        findsOneWidget,
      );
      expect(find.textContaining('— processing'), findsNothing);
    },
  );
}
