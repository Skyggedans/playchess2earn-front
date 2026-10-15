import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/data/api/wallet_api.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/wallet_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_code_refusal.dart';

/// Plays the server: answers each route from [routes] (status, body) and keeps
/// every request, so a test can read what was sent and what was asked again.
class _ServerAdapter implements HttpClientAdapter {
  _ServerAdapter(this.routes);

  final Map<String, (int, Object)> routes;

  final requests = <RequestOptions>[];

  int count(String method, String path) =>
      requests.where((r) => r.method == method && r.path.endsWith(path)).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    final (status, body) =
        routes['${options.method} ${options.path.replaceFirst('http://test', '')}'] ??
        (404, <String, dynamic>{});

    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _withdrawal(String status) => {
  'id': 7,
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

const _balance = {'availableUsd': 1.0, 'pendingUsd': 0.0, 'currency': 'USD'};

(_ServerAdapter, WalletRepositoryImpl) _repository(
  Map<String, (int, Object)> routes,
) {
  final adapter = _ServerAdapter(routes);
  final dio = Dio()..httpClientAdapter = adapter;

  return (
    adapter,
    WalletRepositoryImpl(api: WalletApi(dio, baseUrl: 'http://test')),
  );
}

void main() {
  test('cancelling a withdrawal asks the server and refreshes the balance and '
      'the list', () async {
    final (server, repository) = _repository({
      'POST /wallet/withdrawals/7/cancel': (200, _withdrawal('CANCELLED')),
      'GET /wallet/balance': (200, _balance),
      'GET /wallet/withdrawals': (200, [_withdrawal('CANCELLED')]),
      'GET /wallet/transactions': (200, <Object>[]),
    });
    final container = ProviderContainer(
      overrides: [walletRepositoryProvider.overrideWithValue(repository)],
    );

    addTearDown(container.dispose);

    await container.read(walletBalanceProvider.future);
    await container.read(walletWithdrawalsProvider.future);
    await container.read(walletTransactionsProvider.future);

    final cancelled = await container
        .read(walletActionsProvider.notifier)
        .cancelWithdrawal(7);

    await container.read(walletBalanceProvider.future);
    await container.read(walletWithdrawalsProvider.future);
    await container.read(walletTransactionsProvider.future);

    expect(cancelled.status, WalletWithdrawalStatus.cancelled);
    expect(server.count('POST', '/wallet/withdrawals/7/cancel'), 1);
    expect(server.count('GET', '/wallet/balance'), 2);
    expect(server.count('GET', '/wallet/withdrawals'), 2);
    expect(server.count('GET', '/wallet/transactions'), 2);
  });

  test('a refused cancel says it can no longer be cancelled', () async {
    final (_, repository) = _repository({
      'POST /wallet/withdrawals/7/cancel': (
        409,
        {'error': 'WITHDRAWAL_NOT_CANCELLABLE'},
      ),
    });

    await expectLater(
      repository.cancelWithdrawal(7),
      throwsA(isA<WithdrawalNotCancellableException>()),
    );
  });

  test(
    'a withdrawal past the allowance is filed with awaitVerification',
    () async {
      final (server, repository) = _repository({
        'POST /wallet/withdraw': (200, _withdrawal('AWAITING_KYC')),
      });

      final filed = await repository.withdraw(
        network: .trx,
        token: .usdt,
        toAddress: 'TQrY8m',
        amount: 50,
        awaitVerification: true,
      );

      expect(filed.status, WalletWithdrawalStatus.awaitingKyc);
      expect(
        (server.requests.single.data
            as Map<String, dynamic>)['awaitVerification'],
        isTrue,
      );
    },
  );

  test('an ordinary withdrawal sends no awaitVerification', () async {
    final (server, repository) = _repository({
      'POST /wallet/withdraw': (200, _withdrawal('REQUESTED')),
      'POST /wallet/withdrawal-code': (
        200,
        {
          'sentTo': 'a@b.c',
          'expiresAt': 1,
          'resendAvailableAt': 2,
          'codeLength': 6,
          'attemptsAllowed': 5,
        },
      ),
    });

    await repository.withdraw(
      network: .trx,
      token: .usdt,
      toAddress: 'TQrY8m',
      amount: 50,
    );
    await repository.requestWithdrawalCode(
      network: .trx,
      token: .usdt,
      toAddress: 'TQrY8m',
      amount: 50,
    );

    for (final request in server.requests) {
      expect(
        (request.data as Map<String, dynamic>).containsKey('awaitVerification'),
        isFalse,
      );
    }
  });

  test('a second waiting withdrawal is refused under its own name', () async {
    final (_, repository) = _repository({
      'POST /wallet/withdraw': (409, {'error': 'WITHDRAWAL_AWAITING_KYC'}),
    });

    await expectLater(
      repository.withdraw(
        network: .trx,
        token: .usdt,
        toAddress: 'TQrY8m',
        amount: 50,
        awaitVerification: true,
      ),
      throwsA(isA<WithdrawalAwaitingKycException>()),
    );
  });

  test('a code refusal still reads as a code refusal', () async {
    final (_, repository) = _repository({
      'POST /wallet/withdraw': (409, {'error': 'WITHDRAWAL_CODE_INVALID'}),
    });

    await expectLater(
      repository.withdraw(
        network: .trx,
        token: .usdt,
        toAddress: 'TQrY8m',
        amount: 50,
      ),
      throwsA(
        isA<WithdrawalCodeException>().having(
          (e) => e.reason,
          'reason',
          WithdrawalCodeRefusal.invalid,
        ),
      ),
    );
  });
}
