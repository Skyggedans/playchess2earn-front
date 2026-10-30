import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/wallet_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

void main() {
  test(
    'transaction model maps the type and turns epoch millis into a DateTime',
    () {
      const model = WalletTransactionModel(
        type: .GAME_WIN,
        amount: 17,
        balanceAfter: 27,
        referenceType: 'LobbyGame',
        referenceId: 'lobby-1',
        createdAt: 1735689600000,
      );

      final entity = walletTransactionModelToEntity(model);

      expect(entity.type, WalletTxType.gameWin);
      expect(entity.amount, 17);
      expect(entity.balanceAfter, 27);
      expect(
        entity.createdAt,
        DateTime.fromMillisecondsSinceEpoch(1735689600000),
      );
    },
  );

  test('transaction model maps a referral bonus type', () {
    const model = WalletTransactionModel(
      type: .REFERRAL_BONUS,
      amount: 5,
      balanceAfter: 5,
      referenceType: 'Referral',
      referenceId: '42',
      createdAt: 1735689600000,
    );

    final entity = walletTransactionModelToEntity(model);

    expect(entity.type, WalletTxType.referralBonus);
  });

  test('deposit model maps network, token and status', () {
    const model = WalletDepositModel(
      network: .TRX,
      token: .USDT,
      amount: 10.12,
      amountUsd: 10.12,
      status: .CREDITED,
      txHash: '0xabc',
      confirmations: 20,
    );

    final entity = walletDepositModelToEntity(model);

    expect(entity.network, WalletNetwork.trx);
    expect(entity.token, WalletToken.usdt);
    expect(entity.status, WalletDepositStatus.credited);
    expect(entity.confirmations, 20);
  });

  test('withdrawal model maps status and a null createdAt stays null', () {
    const model = WalletWithdrawalModel(
      id: 5,
      network: .ETH,
      token: .USDC,
      toAddress: '0xdest',
      amount: 50,
      feeUsd: 1,
      totalChargeUsd: 50,
      netAmount: 49,
      feeMode: .DEDUCTED,
      status: .PROCESSING,
    );

    final entity = walletWithdrawalModelToEntity(model);

    expect(entity.network, WalletNetwork.eth);
    expect(entity.status, WalletWithdrawalStatus.processing);
    expect(entity.createdAt, isNull);
    // The chain carries the net; the balance loses the whole amount.
    expect(entity.netAmount, 49);
    expect(entity.feeMode, WalletWithdrawalFeeMode.deducted);
  });

  test('a withdrawal filed under the old rules keeps its own meaning', () {
    // Its amount went out in full and the fee sat on top; reading it under
    // today's rules would understate what left the balance.
    const model = WalletWithdrawalModel(
      id: 6,
      network: .ETH,
      token: .USDC,
      toAddress: '0xdest',
      amount: 50,
      feeUsd: 1,
      totalChargeUsd: 51,
      netAmount: 50,
      feeMode: .ADDED,
      status: .COMPLETED,
    );

    final entity = walletWithdrawalModelToEntity(model);

    expect(entity.feeMode, WalletWithdrawalFeeMode.added);
    expect(entity.netAmount, 50);
    expect(entity.totalChargeUsd, 51);
  });

  test('a deposit request maps its state, timestamps and stray transfers', () {
    const model = WalletDepositIntentModel(
      id: 7,
      network: .ETH,
      token: .USDT,
      address: '0xdeposit',
      expectedAmountUsd: 25,
      receivedAmountUsd: 18,
      state: .PARTIAL,
      rejected: false,
      confirmations: 12,
      confirmationsRequired: 12,
      minDepositUsd: 10,
      explorerTxUrl: 'https://etherscan.io/tx/{tx}',
      expiresAt: 1735689600000,
      deposits: [],
      unmatchedDeposits: [],
      balanceUsd: 42.5,
    );

    final entity = walletDepositIntentModelToEntity(model);

    expect(entity.state, WalletDepositIntentState.partial);
    expect(entity.isRejected, isFalse);
    expect(
      entity.expiresAt,
      DateTime.fromMillisecondsSinceEpoch(1735689600000),
    );
    expect(entity.createdAt, isNull);
  });

  test('a deposit state this build does not know decodes as unknown', () {
    // A deposit screen must not throw over a state the server learned first.
    final model = WalletDepositIntentModel.fromJson(const {
      'id': 7,
      'network': 'ETH',
      'token': 'USDT',
      'address': '0xdeposit',
      'expectedAmountUsd': 25.0,
      'receivedAmountUsd': 0.0,
      'state': 'AWAITING_REVIEW',
      'rejected': false,
      'confirmations': 0,
      'confirmationsRequired': 12,
      'minDepositUsd': 10.0,
      'explorerTxUrl': '',
      'expiresAt': 1735689600000,
      'deposits': <Map<String, dynamic>>[],
      'unmatchedDeposits': <Map<String, dynamic>>[],
      'balanceUsd': 0.0,
    });

    expect(model.state, WalletDepositIntentModelState.UNKNOWN);
    expect(
      walletDepositIntentModelToEntity(model).state,
      WalletDepositIntentState.unknown,
    );
  });

  test('a withdrawal quote renames the wire flags to read as predicates', () {
    const model = WalletWithdrawalQuoteModel(
      network: .TRX,
      withdrawalsEnabled: true,
      feeUsd: 1,
      minAmountUsd: 5,
      dailyLimitUsd: 1000,
      dailyRemainingUsd: 600,
      availableUsd: 482.5,
      maxAmountUsd: 482.5,
      valid: false,
      amountUsd: 2,
      netAmountUsd: 1,
      rejectionReason: 'Minimum withdrawal is 5.00',
    );

    final entity = walletWithdrawalQuoteModelToEntity(model);

    expect(entity.areWithdrawalsEnabled, isTrue);
    expect(entity.isValid, isFalse);
    expect(entity.rejectionReason, 'Minimum withdrawal is 5.00');
    expect(entity.maxAmountUsd, 482.5);
  });

  test('a cancel penalty decodes as its own movement, against its game', () {
    final model = WalletTransactionModel.fromJson(const {
      'type': 'CANCEL_PENALTY',
      'amount': -1.0,
      'balanceAfter': 49.0,
      'referenceType': 'LobbyGame',
      'referenceId': 'g-1',
      'createdAt': 1735689600000,
    });

    final entity = walletTransactionModelToEntity(model);

    expect(model.type, WalletTransactionModelType.CANCEL_PENALTY);
    expect(entity.type, WalletTxType.cancelPenalty);
    expect(entity.referenceId, 'g-1');
  });

  /// What a verdict took, back once an appeal overturned it. It is the money
  /// the accused is told about on the decision screen, so the ledger has to
  /// name it rather than file it under "Other".
  test('a clawback returned on appeal decodes as its own movement', () {
    final model = WalletTransactionModel.fromJson(const {
      'type': 'FAIRPLAY_CLAWBACK_RETURN',
      'amount': 17.0,
      'balanceAfter': 86.5,
      'referenceType': 'TribunalCase',
      'referenceId': '1531',
      'createdAt': 1735689600000,
    });

    expect(
      walletTransactionModelToEntity(model).type,
      WalletTxType.fairPlayClawbackReturn,
    );
  });

  /// The share of a confirmed-case fine the Tribunal pays a reviewer (EG-667).
  test('a moderator review fee decodes as its own movement', () {
    final model = WalletTransactionModel.fromJson(const {
      'type': 'MODERATOR_FEE',
      'amount': 0.4,
      'balanceAfter': 86.9,
      'referenceType': 'TribunalCase',
      'referenceId': '1531',
      'createdAt': 1735689600000,
    });

    expect(model.type, WalletTransactionModelType.MODERATOR_FEE);
    expect(
      walletTransactionModelToEntity(model).type,
      WalletTxType.moderatorFee,
    );
  });

  test('a movement type this build does not know decodes as unknown', () {
    final model = WalletTransactionModel.fromJson(const {
      'type': 'PUZZLE_WIN',
      'amount': 19.0,
      'balanceAfter': 144.0,
      'referenceType': 'PuzzleSession',
      'referenceId': 'pz-1',
      'createdAt': 1735689600000,
    });

    expect(model.type, WalletTransactionModelType.UNKNOWN);
    expect(walletTransactionModelToEntity(model).type, WalletTxType.unknown);
  });

  test('encode reverses the wire enums for the request body', () {
    expect(encodeWalletNetwork(WalletNetwork.trx), WalletModelNetwork.TRX);
    expect(encodeWalletToken(WalletToken.usdc), WalletModelToken.USDC);
  });

  test('format helpers render signed amounts and short hashes', () {
    expect(walletSignedAmount(17), r'+$17.00');
    expect(walletSignedAmount(-5), r'−$5.00');
    expect(walletAmount(-5), r'$5.00');
    expect(walletAmount(420, isCompact: true), r'$420');
    expect(walletAmount(12.5, isCompact: true), r'$12.50');
    expect(walletShortHash('0xabc1234567890def'), '0xabc1…0def');
    expect(walletShortHash(null), '—');
  });

  test('the wire enabled flag becomes the entity isEnabled flag', () {
    final entity = walletAutoWithdrawalModelToEntity(
      const WalletAutoWithdrawalModel(
        enabled: true,
        minThresholdUsd: 5,
        availableAddresses: [
          WalletPayoutAddressModel(network: .ETH, token: .USDT, address: '0xa'),
        ],
        thresholdUsd: 50,
        network: .ETH,
        token: .USDT,
        toAddress: '0xa',
      ),
    );

    expect(entity.isEnabled, isTrue);
    expect(entity.thresholdUsd, 50);
    // Guards the one silent failure mode in the mapper: auto_mappr exempts
    // required List parameters from its unmapped-field build failure, so a
    // dropped/renamed availableAddresses mapping would build green and
    // silently emit an empty list instead of erroring.
    expect(entity.availableAddresses.single.address, '0xa');
    expect(entity.availableAddresses.single.network, WalletNetwork.eth);
  });

  test('the wire enabled flag off stays off on the entity', () {
    final entity = walletAutoWithdrawalModelToEntity(
      const WalletAutoWithdrawalModel(
        enabled: false,
        minThresholdUsd: 5,
        availableAddresses: [
          WalletPayoutAddressModel(network: .ETH, token: .USDT, address: '0xa'),
        ],
      ),
    );

    expect(entity.isEnabled, isFalse);
  });

  test(
    'a user who never set an instruction decodes with nothing configured',
    () {
      // Server ships NON_NULL inclusion: for this user the four nullable
      // keys are omitted from the JSON entirely, not sent as null.
      final model = WalletAutoWithdrawalModel.fromJson(const {
        'enabled': false,
        'minThresholdUsd': 5.0,
        'availableAddresses': <Map<String, dynamic>>[],
      });

      final entity = walletAutoWithdrawalModelToEntity(model);

      expect(entity.isEnabled, isFalse);
      expect(entity.minThresholdUsd, 5);
      expect(entity.availableAddresses, isEmpty);
      expect(entity.thresholdUsd, isNull);
      expect(entity.network, isNull);
      expect(entity.token, isNull);
      expect(entity.toAddress, isNull);
    },
  );

  test('the balance arrives in three buckets that add up to what is held', () {
    final model = WalletBalanceModel.fromJson(const {
      'availableUsd': 42.5,
      'pendingUsd': 54.0,
      'escrowUsd': 5.0,
      'escrowStakeCount': 1,
      'pendingWithdrawalUsd': 49.0,
      'pendingWithdrawalCount': 1,
      'currency': 'USD',
    });

    final entity = walletBalanceModelToEntity(model);

    expect(entity.availableUsd, 42.5);
    expect(entity.escrowUsd, 5);
    expect(entity.escrowStakeCount, 1);
    expect(entity.pendingWithdrawalUsd, 49);
    expect(entity.pendingWithdrawalCount, 1);
    expect(entity.escrowUsd + entity.pendingWithdrawalUsd, entity.pendingUsd);
  });

  test('a balance from a backend without the buckets reads as nothing held', () {
    // The two original fields are all an older deployment sends. A balance that
    // throws on the missing keys would take the header pill down with it.
    final model = WalletBalanceModel.fromJson(const {
      'availableUsd': 42.5,
      'pendingUsd': 0.0,
      'currency': 'USD',
    });

    final entity = walletBalanceModelToEntity(model);

    expect(entity.availableUsd, 42.5);
    expect(entity.escrowUsd, 0);
    expect(entity.escrowStakeCount, 0);
    expect(entity.pendingWithdrawalUsd, 0);
    expect(entity.pendingWithdrawalCount, 0);
  });

  test('a withdrawal carries what its status screen draws a timeline from', () {
    final model = WalletWithdrawalModel.fromJson(const {
      'id': 8,
      'network': 'TRX',
      'token': 'USDT',
      'toAddress': 'TQrY8m',
      'amount': 50.0,
      'feeUsd': 1.0,
      'totalChargeUsd': 50.0,
      'netAmount': 49.0,
      'feeMode': 'DEDUCTED',
      'status': 'PROCESSING',
      'createdAt': 1735689600000,
      'submittedAt': 1735689900000,
      'underReview': false,
      'heldUntil': null,
    });

    final entity = walletWithdrawalModelToEntity(model);

    expect(
      entity.submittedAt,
      DateTime.fromMillisecondsSinceEpoch(1735689900000),
    );
    expect(entity.isUnderReview, isFalse);
    expect(entity.heldUntil, isNull);
    expect(entity.isSettled, isFalse);
  });

  test('a held request says it is waiting, and never says why', () {
    // The wire has no field for the reason, on purpose: a hold can be a
    // fair-play review, and that is never public.
    final model = WalletWithdrawalModel.fromJson(const {
      'id': 9,
      'network': 'TRX',
      'token': 'USDT',
      'toAddress': 'TQrY8m',
      'amount': 50.0,
      'feeUsd': 1.0,
      'totalChargeUsd': 50.0,
      'netAmount': 49.0,
      'feeMode': 'DEDUCTED',
      'status': 'REQUESTED',
      'underReview': true,
    });

    final entity = walletWithdrawalModelToEntity(model);

    expect(entity.isUnderReview, isTrue);
    expect(entity.rejectionReason, isNull);
  });

  test('a completed withdrawal is done moving', () {
    const model = WalletWithdrawalModel(
      id: 10,
      network: .ETH,
      token: .USDC,
      toAddress: '0xdest',
      amount: 50,
      feeUsd: 1,
      totalChargeUsd: 50,
      netAmount: 49,
      feeMode: .DEDUCTED,
      status: .COMPLETED,
    );

    expect(walletWithdrawalModelToEntity(model).isSettled, isTrue);
  });

  Map<String, dynamic> withdrawalJson(String status) => {
    'id': 20,
    'network': 'TRX',
    'token': 'USDT',
    'toAddress': 'TQrY8m',
    'amount': 50.0,
    'feeUsd': 1.0,
    'totalChargeUsd': 50.0,
    'netAmount': 49.0,
    'feeMode': 'DEDUCTED',
    'status': status,
  };

  test('a withdrawal carries the time of every step it has reached', () {
    final json = {
      ...withdrawalJson('COMPLETED'),
      'createdAt': 1735689600000,
      'approvedAt': 1735689700000,
      'completedAt': 1735689800000,
      'cancelledAt': 1735689900000,
      'reviewStartedAt': 1735690000000,
      'kycReleasedAt': 1735690100000,
    };

    final entity = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson(json),
    );

    expect(
      entity.approvedAt,
      DateTime.fromMillisecondsSinceEpoch(1735689700000),
    );
    expect(
      entity.completedAt,
      DateTime.fromMillisecondsSinceEpoch(1735689800000),
    );
    expect(
      entity.cancelledAt,
      DateTime.fromMillisecondsSinceEpoch(1735689900000),
    );
    expect(
      entity.reviewStartedAt,
      DateTime.fromMillisecondsSinceEpoch(1735690000000),
    );
    expect(
      entity.kycReleasedAt,
      DateTime.fromMillisecondsSinceEpoch(1735690100000),
    );
  });

  test('a withdrawal from an older server has no step times and the default '
      'review time', () {
    final entity = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson(withdrawalJson('REQUESTED')),
    );

    expect(entity.approvedAt, isNull);
    expect(entity.kycReleasedAt, isNull);
    expect(entity.queuePosition, isNull);
    expect(entity.reviewEtaHours, 2);
    expect(entity.isCancellable, isFalse);
  });

  test('the server\'s cancel verdict and the queue position reach the '
      'entity', () {
    final entity = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson({
        ...withdrawalJson('REQUESTED'),
        'cancellable': true,
        'queuePosition': 3,
        'reviewEtaHours': 4,
      }),
    );

    expect(entity.isCancellable, isTrue);
    expect(entity.queuePosition, 3);
    expect(entity.reviewEtaHours, 4);
  });

  test('a completed withdrawal knows how long it took', () {
    final done = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson({
        ...withdrawalJson('COMPLETED'),
        'createdAt': 1735689600000,
        'completedAt': 1735689600000 + 90000,
      }),
    );

    final open = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson({
        ...withdrawalJson('PROCESSING'),
        'createdAt': 1735689600000,
      }),
    );

    expect(done.totalTime, const Duration(seconds: 90));
    expect(open.totalTime, isNull);
  });

  test('a network says how long a payout takes', () {
    Map<String, dynamic> network(Map<String, dynamic> extra) => {
      'network': 'ETH',
      'supportedTokens': ['USDT'],
      'confirmationsRequired': 12,
      'withdrawalFeeUsd': 1.0,
      'minWithdrawalUsd': 10.0,
      'dailyWithdrawalLimitUsd': 1000.0,
      'explorerTxUrl': '',
      ...extra,
    };

    final known = walletNetworkInfoModelToEntity(
      WalletNetworkInfoModel.fromJson(network({'withdrawalEtaMinutes': 5})),
    );

    final unknown = walletNetworkInfoModelToEntity(
      WalletNetworkInfoModel.fromJson(network({})),
    );

    expect(known.withdrawalEtaMinutes, 5);
    expect(unknown.withdrawalEtaMinutes, 0);
  });

  test('the quote says when today\'s limit resets', () {
    final json = {
      'network': 'TRX',
      'withdrawalsEnabled': true,
      'feeUsd': 1.0,
      'minAmountUsd': 10.0,
      'dailyLimitUsd': 1000.0,
      'dailyRemainingUsd': 900.0,
      'availableUsd': 50.0,
      'maxAmountUsd': 50.0,
      'valid': true,
    };

    final withReset = walletWithdrawalQuoteModelToEntity(
      WalletWithdrawalQuoteModel.fromJson({
        ...json,
        'dailyResetsAt': 1735776000000,
      }),
    );

    final without = walletWithdrawalQuoteModelToEntity(
      WalletWithdrawalQuoteModel.fromJson(json),
    );

    expect(
      withReset.dailyResetsAt,
      DateTime.fromMillisecondsSinceEpoch(1735776000000),
    );
    expect(without.dailyResetsAt, isNull);
  });

  test(
    'an unknown withdrawal status decodes as unknown instead of failing the list',
    () {
      final models = [
        withdrawalJson('SOMETHING_NEW'),
        withdrawalJson('COMPLETED'),
      ].map(WalletWithdrawalModel.fromJson).map(walletWithdrawalModelToEntity);

      expect(models.map((w) => w.status), [
        WalletWithdrawalStatus.unknown,
        WalletWithdrawalStatus.completed,
      ]);
    },
  );

  test('a cancelled and a waiting withdrawal decode to their own statuses', () {
    final cancelled = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson(withdrawalJson('CANCELLED')),
    );
    final waiting = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson(withdrawalJson('AWAITING_KYC')),
    );

    expect(cancelled.status, WalletWithdrawalStatus.cancelled);
    expect(waiting.status, WalletWithdrawalStatus.awaitingKyc);
  });

  test('a cancelled request is settled and a request waiting for '
      'verification is not', () {
    final cancelled = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson(withdrawalJson('CANCELLED')),
    );
    final waiting = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson(withdrawalJson('AWAITING_KYC')),
    );

    expect(cancelled.isSettled, isTrue);
    expect(waiting.isSettled, isFalse);
  });

  test('an unknown status is not polled', () {
    final unknown = walletWithdrawalModelToEntity(
      WalletWithdrawalModel.fromJson(withdrawalJson('SOMETHING_NEW')),
    );

    expect(unknown.isSettled, isTrue);
  });
}
