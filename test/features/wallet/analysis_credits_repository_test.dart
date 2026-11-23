import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/wallet/data/api/analysis_credits_api.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/wallet_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/wallet.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/analysis_credits_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// Answers the credits endpoints with what the test hands it, and keeps what
/// was sent.
class _Server extends Interceptor {
  _Server({this.status = 200, this.body});

  final int status;
  final Object? body;
  final List<RequestOptions> requests = [];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    requests.add(options);

    final response = Response<Object?>(
      requestOptions: options,
      statusCode: status,
      data: body,
    );

    if (status >= 400) {
      handler.reject(
        DioException(
          requestOptions: options,
          response: response,
          type: .badResponse,
        ),
      );

      return;
    }

    handler.resolve(response);
  }
}

AnalysisCreditsRepositoryImpl _repository(_Server server) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..interceptors.add(server);

  return AnalysisCreditsRepositoryImpl(
    api: AnalysisCreditsApi(dio, baseUrl: 'https://api.test'),
  );
}

Future<AnalysisCreditPurchaseRefusal?> _refusalOf(
  int status,
  String? code,
) async {
  final repository = _repository(
    _Server(status: status, body: {'error': ?code, 'message': 'No'}),
  );

  try {
    await repository.purchase(packId: 'credits-10', idempotencyKey: 'k' * 32);
  } on AnalysisCreditPurchaseException catch (error) {
    return error.reason;
  }

  return null;
}

void main() {
  test('the packs and their prices are the server\'s, in its order', () async {
    final repository = _repository(
      _Server(
        body: {
          'balance': 3,
          'questionsPerCredit': 10,
          'packs': [
            {'id': 'credits-10', 'credits': 10, 'priceUsd': 1.00},
            {'id': 'credits-50', 'credits': 50, 'priceUsd': 4.00},
            {'id': 'credits-200', 'credits': 200, 'priceUsd': 12.00},
          ],
        },
      ),
    );

    final credits = await repository.getCredits();

    expect(credits.balance, 3);
    expect(credits.questionsPerCredit, 10);
    expect(
      credits.packs.map((pack) => (pack.id, pack.credits, pack.priceUsd)),
      [
        ('credits-10', 10, 1.0),
        ('credits-50', 50, 4.0),
        ('credits-200', 200, 12.0),
      ],
    );
  });

  test(
    'a purchase sends the pack and the key, and reads what it left',
    () async {
      final server = _Server(
        body: {
          'balance': 11,
          'credits': 10,
          'priceUsd': 1.00,
          'availableUsd': 4.00,
          'replayed': true,
        },
      );

      final bought = await _repository(
        server,
      ).purchase(packId: 'credits-10', idempotencyKey: 'abc123def456');

      expect(
        server.requests.single.path,
        endsWith('/analysis/credits/purchase'),
      );
      expect(server.requests.single.method, 'POST');
      expect(jsonDecode(jsonEncode(server.requests.single.data)), {
        'packId': 'credits-10',
        'idempotencyKey': 'abc123def456',
      });
      expect(bought.balance, 11);
      expect(bought.availableUsd, 4.0);
      expect(bought.isReplayed, isTrue);
    },
  );

  test(
    'each refusal reads as its own reason, by the server\'s code first',
    () async {
      expect(
        await _refusalOf(402, 'ANALYSIS_INSUFFICIENT_FUNDS'),
        AnalysisCreditPurchaseRefusal.insufficientFunds,
      );
      expect(
        await _refusalOf(423, 'RG_TIMEOUT_ACTIVE'),
        AnalysisCreditPurchaseRefusal.paused,
      );
      expect(
        await _refusalOf(423, 'RG_SELF_EXCLUDED'),
        AnalysisCreditPurchaseRefusal.paused,
      );
      expect(
        await _refusalOf(423, null),
        AnalysisCreditPurchaseRefusal.accountLocked,
      );
      expect(
        await _refusalOf(404, null),
        AnalysisCreditPurchaseRefusal.packUnavailable,
      );
      expect(
        await _refusalOf(409, 'ANALYSIS_PURCHASE_KEY_REUSED'),
        AnalysisCreditPurchaseRefusal.failed,
      );
      expect(await _refusalOf(500, null), AnalysisCreditPurchaseRefusal.failed);
    },
  );

  test('a purchase shows in the wallet history under its own label', () {
    final entity = walletTransactionModelToEntity(
      WalletTransactionModel.fromJson(const {
        'type': 'AI_ANALYSIS_PURCHASE',
        'amount': -4.0,
        'balanceAfter': 1.0,
        'referenceType': 'AnalysisCreditPurchase',
        'referenceId': 'abc123def456',
        'createdAt': 1735689600000,
      }),
    );

    expect(entity.type, WalletTxType.aiAnalysisPurchase);
    expect(entity.amount, -4.0);
  });
}
