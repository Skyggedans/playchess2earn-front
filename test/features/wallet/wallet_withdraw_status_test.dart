import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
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

WalletWithdrawal _withdrawal({
  WalletWithdrawalStatus status = .requested,
  String? txHash,
  String? rejectionReason,
  String? failureReason,
  DateTime? submittedAt,
  bool isUnderReview = false,
  DateTime? heldUntil,
}) => WalletWithdrawal(
  id: 12,
  network: .trx,
  token: .usdt,
  toAddress: 'TQrY8mSomeDestinationAddress0000',
  amount: 50,
  feeUsd: 1,
  totalChargeUsd: 50,
  netAmount: 49,
  feeMode: .deducted,
  status: status,
  txHash: txHash,
  rejectionReason: rejectionReason,
  failureReason: failureReason,
  createdAt: DateTime(2026, 6, 13, 14, 2),
  submittedAt: submittedAt,
  isUnderReview: isUnderReview,
  heldUntil: heldUntil,
);

Future<void> _pump(
  WidgetTester tester, {
  required List<WalletWithdrawal> withdrawals,
  int id = 12,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _networks),
        walletWithdrawalsProvider.overrideWith((ref) async => withdrawals),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: WalletWithdrawStatusDialog(id: id)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a filed request opens on the step it is actually on', (
    tester,
  ) async {
    await _pump(tester, withdrawals: [_withdrawal()]);

    expect(find.text(r'Withdrawal $50.00'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Queued'), findsOneWidget);
    expect(
      find.text('Filed and reserved. It moves as soon as a payout slot opens.'),
      findsOneWidget,
    );
    // Nothing has been broadcast, so there is nothing to link to yet.
    expect(find.textContaining('View on explorer'), findsNothing);
  });

  testWidgets('a request being looked at says so, and never says why', (
    tester,
  ) async {
    // A hold can be a fair-play review; the wire carries no reason and the
    // screen invents none.
    await _pump(tester, withdrawals: [_withdrawal(isUnderReview: true)]);

    expect(find.text('Manual review'), findsOneWidget);
    expect(find.text('Quick manual check'), findsOneWidget);
    expect(find.textContaining('Your money stays reserved'), findsOneWidget);
  });

  testWidgets('a timed hold shows its clock rather than a review', (
    tester,
  ) async {
    await _pump(
      tester,
      withdrawals: [_withdrawal(heldUntil: DateTime(2026, 6, 15, 9, 30))],
    );

    expect(find.text('Held until Jun 15, 09:30'), findsOneWidget);
    expect(find.text('Quick manual check'), findsNothing);
  });

  testWidgets('a broadcast request carries its hash and a way to check it', (
    tester,
  ) async {
    await _pump(
      tester,
      withdrawals: [
        _withdrawal(
          status: .processing,
          txHash: 'f2c4aa00000000000000000000008a1d',
          submittedAt: DateTime(2026, 6, 13, 14, 5),
        ),
      ],
    );

    expect(find.text('Processing'), findsWidgets);
    expect(find.text('Jun 13, 14:05'), findsOneWidget);
    expect(find.text('f2c4aa…8a1d'), findsOneWidget);
  });

  testWidgets('a completed payout says what arrived where', (tester) async {
    await _pump(
      tester,
      withdrawals: [
        _withdrawal(
          status: .completed,
          txHash: 'f2c4aa00000000000000000000008a1d',
          submittedAt: DateTime(2026, 6, 13, 14, 5),
        ),
      ],
    );

    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Arrived'), findsOneWidget);
    // The net, not the charge: the chain carries what is left after the fee.
    expect(find.textContaining(r'$49.00 sent to'), findsOneWidget);
  });

  testWidgets('a refusal names the reason and says the money came back', (
    tester,
  ) async {
    // The one thing a rejected payout has to answer: where is my money now.
    await _pump(
      tester,
      withdrawals: [
        _withdrawal(
          status: .rejected,
          rejectionReason: 'Destination address failed screening',
        ),
      ],
    );

    expect(find.text('Rejected'), findsWidgets);
    expect(find.text('Destination address failed screening'), findsOneWidget);
    expect(
      find.textContaining(r'$50.00 is back on your available'),
      findsOneWidget,
    );
    // A refused request never pretends to still be on its way.
    expect(find.text('Arrived'), findsNothing);
  });

  testWidgets('a payout the chain refused says what the chain said', (
    tester,
  ) async {
    // A failure records failureReason, never rejectionReason — reading only
    // the latter had this screen claiming nothing was recorded.
    await _pump(
      tester,
      withdrawals: [
        _withdrawal(
          status: .failed,
          failureReason: 'On-chain transaction reverted',
        ),
      ],
    );

    expect(find.text("Couldn't be sent"), findsOneWidget);
    expect(find.text('On-chain transaction reverted'), findsOneWidget);
  });

  testWidgets('a refusal with no recorded reason still says one is missing', (
    tester,
  ) async {
    await _pump(tester, withdrawals: [_withdrawal(status: .failed)]);

    expect(find.text("Couldn't be sent"), findsOneWidget);
    expect(find.text('No reason was recorded.'), findsOneWidget);
  });

  testWidgets('an id that is not this user\'s withdrawal says so plainly', (
    tester,
  ) async {
    await _pump(tester, withdrawals: [_withdrawal()], id: 999);

    expect(find.text("We couldn't find that withdrawal."), findsOneWidget);
  });

  testWidgets('a cancelled request is not called in progress', (tester) async {
    await _pump(tester, withdrawals: [_withdrawal(status: .cancelled)]);

    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('In progress'), findsNothing);
  });
}
