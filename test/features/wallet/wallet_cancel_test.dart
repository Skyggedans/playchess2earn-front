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

  /// What went over the wire for each request, decoded from the bytes sent.
  final bodies = <Map<String, dynamic>>[];

  int count(String method, String path) =>
      requests.where((r) => r.method == method && r.path.endsWith(path)).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    if (requestStream != null) {
      final bytes = await requestStream.expand((chunk) => chunk).toList();

      bodies.add(jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>);
    }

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
  final dio = Dio(BaseOptions(contentType: Headers.jsonContentType))
    ..httpClientAdapter = adapter;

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
      expect(server.bodies.single['awaitVerification'], isTrue);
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

    expect(server.bodies, hasLength(2));

    for (final body in server.bodies) {
      expect(body.containsKey('awaitVerification'), isFalse);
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

  group('the code request', () {
    Future<WalletWithdrawalCode> ask(WalletRepositoryImpl repository) =>
        repository.requestWithdrawalCode(
          network: .trx,
          token: .usdt,
          toAddress: 'TQrY8m',
          amount: 50,
        );

    test('a 404 or a 503 means the server has no code step', () async {
      for (final status in [404, 503]) {
        final (_, repository) = _repository({
          'POST /wallet/withdrawal-code': (
            status,
            {'message': 'Withdrawal confirmation is not enabled'},
          ),
        });

        await expectLater(
          ask(repository),
          throwsA(isA<WithdrawalCodeNotOfferedException>()),
          reason: '$status',
        );
      }
    });

    test('a 429 is a throttled refusal', () async {
      final (_, repository) = _repository({
        'POST /wallet/withdrawal-code': (
          429,
          {'error': 'WITHDRAWAL_CODE_THROTTLED'},
        ),
      });

      await expectLater(
        ask(repository),
        throwsA(
          isA<WithdrawalCodeException>().having(
            (e) => e.reason,
            'reason',
            WithdrawalCodeRefusal.throttled,
          ),
        ),
      );
    });

    test('a second waiting withdrawal is refused under its own name before a '
        'code is sent', () async {
      final (_, repository) = _repository({
        'POST /wallet/withdrawal-code': (
          409,
          {'error': 'WITHDRAWAL_AWAITING_KYC'},
        ),
      });

      await expectLater(
        ask(repository),
        throwsA(isA<WithdrawalAwaitingKycException>()),
      );
    });

    test('any other failure stays a failure', () async {
      final (_, repository) = _repository({
        'POST /wallet/withdrawal-code': (500, {'message': 'boom'}),
      });

      await expectLater(ask(repository), throwsA(isA<DioException>()));
    });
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
