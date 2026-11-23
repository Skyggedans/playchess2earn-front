import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/data/api/analysis_api.dart';
import 'package:playchess2earn/src/features/analysis/data/datasources/analysis_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/repositories/analysis_repository_impl.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';

/// Answers the unlock endpoints with what the test hands it.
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

AnalysisRepositoryImpl _repository(_Server server) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..interceptors.add(server);

  return AnalysisRepositoryImpl(
    remoteDataSource: AnalysisRemoteDataSource(
      AnalysisApi(dio, baseUrl: 'https://api.test'),
    ),
  );
}

Future<AnalysisUnlockRefusal?> _refusalOf(int status, [String? code]) async {
  try {
    await _repository(
      _Server(status: status, body: {'error': ?code}),
    ).unlock('g1', 1);
  } on AnalysisUnlockException catch (error) {
    return error.reason;
  }

  return null;
}

void main() {
  test('the unlock state of a round is read for that round', () async {
    final server = _Server(
      body: {
        'unlocked': true,
        'questionsLeft': 4,
        'creditBalance': 2,
        'questionsPerCredit': 10,
      },
    );

    final unlock = await _repository(server).getUnlock('g1', 2);

    expect(server.requests.single.path, endsWith('/game/g1/analysis/unlock'));
    expect(server.requests.single.queryParameters, {'round': 2});
    expect(unlock.isUnlocked, isTrue);
    expect(unlock.questionsLeft, 4);
    expect(unlock.creditBalance, 2);
    expect(unlock.areQuestionsExhausted, isFalse);
  });

  test('spending a credit posts the round', () async {
    final server = _Server(
      body: {
        'unlocked': true,
        'questionsLeft': 10,
        'creditBalance': 0,
        'questionsPerCredit': 10,
      },
    );

    await _repository(server).unlock('g1', 1);

    expect(server.requests.single.method, 'POST');
    expect(jsonDecode(jsonEncode(server.requests.single.data)), {'round': 1});
  });

  test('each refusal reads as its own reason', () async {
    expect(
      await _refusalOf(402, 'ANALYSIS_NO_CREDITS'),
      AnalysisUnlockRefusal.noCredits,
    );
    expect(
      await _refusalOf(409, 'COACH_GAME_NOT_FINISHED'),
      AnalysisUnlockRefusal.gameNotFinished,
    );
    expect(
      await _refusalOf(409, 'COACH_ANALYSIS_NOT_READY'),
      AnalysisUnlockRefusal.analysisNotReady,
    );
    expect(
      await _refusalOf(503, 'COACH_UNAVAILABLE'),
      AnalysisUnlockRefusal.unavailable,
    );
    expect(await _refusalOf(401), AnalysisUnlockRefusal.signedOut);
    expect(await _refusalOf(404), AnalysisUnlockRefusal.notFound);
    expect(await _refusalOf(500), AnalysisUnlockRefusal.failed);
  });
}
