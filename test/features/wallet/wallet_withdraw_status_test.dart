import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_code_refusal.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/cancel_wallet_withdrawal_use_case.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

import '../../support/fake_support_chat.dart';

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
  DateTime? approvedAt,
  DateTime? completedAt,
  DateTime? cancelledAt,
  DateTime? reviewStartedAt,
  int? queuePosition,
  int reviewEtaHours = 2,
  bool isCancellable = false,
  double totalChargeUsd = 50,
  WalletWithdrawalFeeMode feeMode = .deducted,
}) => WalletWithdrawal(
  id: 12,
  network: .trx,
  token: .usdt,
  toAddress: 'TQrY8mSomeDestinationAddress0000',
  amount: 50,
  feeUsd: 1,
  totalChargeUsd: totalChargeUsd,
  netAmount: 49,
  feeMode: feeMode,
  status: status,
  txHash: txHash,
  rejectionReason: rejectionReason,
  failureReason: failureReason,
  createdAt: DateTime(2026, 6, 13, 14, 2),
  submittedAt: submittedAt,
  isUnderReview: isUnderReview,
  heldUntil: heldUntil,
  approvedAt: approvedAt,
  completedAt: completedAt,
  cancelledAt: cancelledAt,
  reviewStartedAt: reviewStartedAt,
  queuePosition: queuePosition,
  reviewEtaHours: reviewEtaHours,
  isCancellable: isCancellable,
);

/// A cancel that records the ids it was asked for and answers as told.
class _FakeCancel implements CancelWalletWithdrawalUseCase {
  _FakeCancel({this.error});

  final Object? error;
  final List<int> calls = [];

  @override
  Future<WalletWithdrawal> call({required int id}) async {
    calls.add(id);

    final failure = error;

    if (failure != null) throw failure;

    return _withdrawal(status: .cancelled);
  }
}

KycStanding _standing(KycStatus status) => KycStanding(
  status: status,
  isVerified: false,
  reviewEtaHours: 24,
  canSubmit: true,
  maxDocumentBytes: 1000,
);

Future<void> _pump(
  WidgetTester tester, {
  required List<WalletWithdrawal> withdrawals,
  int id = 12,
  CancelWalletWithdrawalUseCase? cancel,
  KycStatus kycStatus = .notStarted,
  Future<List<WalletWithdrawal>> Function()? refreshed,
}) async {
  var fetches = 0;

  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      // A fresh scope per pump: a second pumpWidget would keep the first's
      // overrides.
      key: UniqueKey(),
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _networks),
        supportChatBridgeProvider.overrideWithValue(_chat),
        // The first read is [withdrawals]; every read after it, such as the
        // one a cancel asks for, is [refreshed] when there is one.
        walletWithdrawalsProvider.overrideWith((ref) {
          fetches++;

          final next = refreshed;

          return fetches > 1 && next != null
              ? next()
              : Future.value(withdrawals);
        }),
        kycStandingProvider.overrideWith((ref) async => _standing(kycStatus)),
        if (cancel != null)
          cancelWalletWithdrawalUseCaseProvider.overrideWithValue(cancel),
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

late FakeSupportChat _chat;

void main() {
  setUp(() => _chat = FakeSupportChat());

  testWidgets('a filed request opens on the step it is actually on', (
    tester,
  ) async {
    await _pump(tester, withdrawals: [_withdrawal()]);

    expect(find.text(r'Withdrawal $50.00'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Queued'), findsOneWidget);
    expect(
      find.text(
        'Request filed and the amount set aside. It goes out when its turn in '
        'the payout queue comes.',
      ),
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
    expect(find.text('Manual check'), findsOneWidget);
    expect(find.textContaining('The amount stays set aside'), findsOneWidget);
  });

  testWidgets('a timed hold shows its clock rather than a review', (
    tester,
  ) async {
    await _pump(
      tester,
      withdrawals: [_withdrawal(heldUntil: DateTime(2026, 6, 15, 9, 30))],
    );

    expect(find.text('On hold until Jun 15, 09:30'), findsOneWidget);
    expect(find.text('Manual check'), findsNothing);
  });

  testWidgets('an approved request is being signed and has no hash yet', (
    tester,
  ) async {
    // The stage the E2E cannot hold still long enough to see: on the stand a
    // payout is approved, sent and confirmed within a few seconds.
    await _pump(
      tester,
      withdrawals: [
        _withdrawal(
          status: .approved,
          approvedAt: DateTime(2026, 6, 13, 14, 3),
        ),
      ],
    );

    expect(find.text('Processing'), findsWidgets);
    expect(
      find.text('Signing and broadcasting the transaction.'),
      findsOneWidget,
    );
    expect(
      find.text('The transaction hash appears here once it is broadcast.'),
      findsOneWidget,
    );
    expect(find.text('Jun 13, 14:03'), findsOneWidget);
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
    expect(find.text('Credited to your wallet'), findsOneWidget);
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
      find.textContaining(r'$50.00 set aside is back on your available'),
      findsOneWidget,
    );
    // A refused request never pretends to still be on its way.
    expect(find.text('Credited to your wallet'), findsNothing);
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

  testWidgets('every step a request has reached shows its time', (
    tester,
  ) async {
    await _pump(
      tester,
      withdrawals: [
        _withdrawal(
          status: .completed,
          txHash: 'f2c4aa00000000000000000000008a1d',
          approvedAt: DateTime(2026, 6, 13, 14, 3),
          submittedAt: DateTime(2026, 6, 13, 14, 5),
          completedAt: DateTime(2026, 6, 13, 14, 9),
        ),
      ],
    );

    expect(find.text('Jun 13, 14:02'), findsOneWidget);
    expect(find.text('Jun 13, 14:03'), findsOneWidget);
    expect(find.text('Jun 13, 14:05'), findsOneWidget);
    expect(find.text('Jun 13, 14:09'), findsOneWidget);
  });

  testWidgets('a request under review shows when the check began', (
    tester,
  ) async {
    await _pump(
      tester,
      withdrawals: [
        _withdrawal(
          isUnderReview: true,
          reviewStartedAt: DateTime(2026, 6, 13, 14, 20),
        ),
      ],
    );

    expect(find.text('Jun 13, 14:20'), findsOneWidget);
  });

  testWidgets('a queued request says its place in the queue', (tester) async {
    await _pump(tester, withdrawals: [_withdrawal(queuePosition: 3)]);

    expect(
      find.textContaining('Position 3 in the payout queue.'),
      findsOneWidget,
    );
    expect(find.textContaining('You can cancel'), findsNothing);

    await _pump(
      tester,
      withdrawals: [_withdrawal(queuePosition: 1, isCancellable: true)],
    );

    expect(
      find.textContaining(
        'You can cancel it — the amount returns to your balance at once.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a completed payout says how long it took in total', (
    tester,
  ) async {
    Future<void> total(Duration took, String said) async {
      await _pump(
        tester,
        withdrawals: [
          _withdrawal(
            status: .completed,
            completedAt: DateTime(2026, 6, 13, 14, 2).add(took),
          ),
        ],
      );

      expect(find.textContaining('Total time: $said'), findsOneWidget);
    }

    await total(const Duration(minutes: 12), '12 minutes');
    await total(const Duration(seconds: 30), 'under a minute');
    await total(const Duration(minutes: 72), '1 h 12 m');
  });

  testWidgets(
    'a payout without a completion time says nothing about the total',
    (tester) async {
      await _pump(tester, withdrawals: [_withdrawal(status: .completed)]);

      expect(find.textContaining('Total time'), findsNothing);
      expect(find.text('Credited to your wallet'), findsOneWidget);
    },
  );

  testWidgets(
    'a cancellable request offers a free cancel and the cancel calls the server back',
    (tester) async {
      final cancel = _FakeCancel();

      await _pump(
        tester,
        withdrawals: [_withdrawal(isCancellable: true)],
        cancel: cancel,
        refreshed: () async => [_withdrawal(status: .cancelled)],
      );

      expect(find.text('Cancel withdrawal'), findsOneWidget);
      expect(
        find.text(
          'While it is queued, cancelling is free and immediate — the amount '
          'goes straight back to your available balance.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel withdrawal'));
      await tester.pumpAndSettle();

      expect(cancel.calls, [12]);
    },
  );

  testWidgets('a cancel that went through keeps its spinner until the list '
      'says cancelled', (tester) async {
    final list = Completer<List<WalletWithdrawal>>();
    final cancel = _FakeCancel();

    await _pump(
      tester,
      withdrawals: [_withdrawal(isCancellable: true)],
      cancel: cancel,
      refreshed: () => list.future,
    );

    await tester.tap(find.text('Cancel withdrawal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Cancelled on the server, not yet on screen. Offering the cancel again
    // here would only earn a second tap the "already on its way" refusal.
    expect(cancel.calls, [12]);
    expect(find.text('Cancel withdrawal'), findsNothing);

    await tester.tap(find.byKey(E2eKeys.withdrawCancel));
    await tester.pump(const Duration(milliseconds: 50));

    expect(cancel.calls, [12]);

    list.complete([_withdrawal(status: .cancelled)]);
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.withdrawCancel), findsNothing);
    expect(find.text('Cancelled by you'), findsOneWidget);
  });

  testWidgets('a request that cannot be cancelled offers no cancel', (
    tester,
  ) async {
    await _pump(tester, withdrawals: [_withdrawal()]);

    expect(find.text('Cancel withdrawal'), findsNothing);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets(
    'a cancel that comes too late says the money is already on its way',
    (tester) async {
      final cancel = _FakeCancel(
        error: const WithdrawalNotCancellableException(),
      );

      await _pump(
        tester,
        withdrawals: [_withdrawal(isCancellable: true)],
        cancel: cancel,
      );

      await tester.tap(find.text('Cancel withdrawal'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'This withdrawal can no longer be cancelled — it is already on its way.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('any other cancel failure shows an error line', (tester) async {
    final cancel = _FakeCancel(error: StateError('boom'));

    await _pump(
      tester,
      withdrawals: [_withdrawal(isCancellable: true)],
      cancel: cancel,
    );

    await tester.tap(find.text('Cancel withdrawal'));
    await tester.pumpAndSettle();

    expect(find.textContaining('boom'), findsOneWidget);
  });

  testWidgets(
    'a request under review explains the check without naming why, and offers a human',
    (tester) async {
      // Filed when the fee came on top: $51 is reserved for a $50 payout, and
      // the reserved figure is the one the panel promises stays put.
      await _pump(
        tester,
        withdrawals: [
          _withdrawal(
            isUnderReview: true,
            reviewEtaHours: 4,
            totalChargeUsd: 51,
            feeMode: .added,
          ),
        ],
      );

      expect(find.text('Why this withdrawal is being checked'), findsOneWidget);
      expect(
        find.textContaining('Some withdrawals are checked by a person'),
        findsOneWidget,
      );
      expect(
        find.text(
          r'Your $51.00 stays set aside for this withdrawal the whole time.',
        ),
        findsOneWidget,
      );
      expect(find.text('Most reviews finish within 4 hours.'), findsOneWidget);
      expect(find.text('Nothing is needed from you.'), findsOneWidget);
      expect(find.text('Contact support'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
      expect(find.textContaining('fair-play'), findsNothing);
      expect(find.textContaining('e-mail'), findsNothing);
    },
  );

  testWidgets(
    "talking to a human opens the chat under the withdrawal's number",
    (tester) async {
      await _pump(tester, withdrawals: [_withdrawal(isUnderReview: true)]);

      await tester.ensureVisible(find.byKey(E2eKeys.withdrawTalkToHuman));
      await tester.tap(find.byKey(E2eKeys.withdrawTalkToHuman));
      await tester.pump();

      expect(_chat.opened, ['Withdrawal #12']);
    },
  );

  testWidgets(
    'a cancelled request says it was cancelled by you and the money is back',
    (tester) async {
      await _pump(
        tester,
        withdrawals: [
          _withdrawal(
            status: .cancelled,
            cancelledAt: DateTime(2026, 6, 13, 14, 30),
          ),
        ],
      );

      expect(find.text('Cancelled by you'), findsOneWidget);
      expect(find.text('Jun 13, 14:30'), findsOneWidget);
      expect(
        find.text(r'$50.00 is back in your available balance.'),
        findsOneWidget,
      );
      expect(find.text('View history'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
    },
  );

  testWidgets(
    'a request waiting for verification offers the check and a cancel',
    (tester) async {
      await _pump(
        tester,
        withdrawals: [_withdrawal(status: .awaitingKyc, isCancellable: true)],
      );

      expect(find.text('Waiting for verification'), findsOneWidget);
      expect(find.text('Identity check'), findsOneWidget);
      expect(
        find.text(
          'This withdrawal goes out by itself once your identity check passes.',
        ),
        findsOneWidget,
      );
      expect(find.text('Verify identity'), findsOneWidget);
      expect(find.text('Cancel withdrawal'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
    },
  );

  testWidgets('a verification already in review is not asked for again', (
    tester,
  ) async {
    await _pump(
      tester,
      withdrawals: [_withdrawal(status: .awaitingKyc)],
      kycStatus: .inReview,
    );

    expect(find.text('Verify identity'), findsNothing);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets(
    'a completed payout offers the history and a close, never the lobby',
    (tester) async {
      await _pump(tester, withdrawals: [_withdrawal(status: .completed)]);

      expect(find.text('View history'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
      expect(find.textContaining('lobby'), findsNothing);
    },
  );

  testWidgets('a status this client does not know is not called in progress', (
    tester,
  ) async {
    await _pump(tester, withdrawals: [_withdrawal(status: .unknown)]);

    expect(find.text('Status unknown'), findsOneWidget);
    expect(find.text('In progress'), findsNothing);
    expect(find.text('Queued'), findsOneWidget);
    expect(find.text('Processing'), findsNothing);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('the screen\'s controls carry their e2e keys', (tester) async {
    await _pump(
      tester,
      withdrawals: [_withdrawal(status: .awaitingKyc, isCancellable: true)],
    );

    expect(find.byKey(E2eKeys.withdrawStatusChip), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawCancel), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawVerify), findsOneWidget);
    expect(find.byKey(E2eKeys.withdrawStatusClose), findsOneWidget);

    await _pump(tester, withdrawals: [_withdrawal(isUnderReview: true)]);

    expect(find.byKey(E2eKeys.withdrawTalkToHuman), findsOneWidget);

    await _pump(tester, withdrawals: [_withdrawal(status: .completed)]);

    expect(find.byKey(E2eKeys.withdrawViewHistory), findsOneWidget);
  });
}
