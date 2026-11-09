import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/client_error_interceptor.dart';
import 'package:playchess2earn/src/core/network/session/token_interceptor.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// Answers every request with [statusCode], so a test can make the original
/// request (and its post-refresh retry) 401 without a live backend.
class _StatusAdapter implements HttpClientAdapter {
  _StatusAdapter(this.statusCode);

  final int statusCode;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;

    return ResponseBody.fromString(
      '{}',
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// [retryStatus] is what the post-refresh replay answers. [sink], when given,
/// puts the error reporter after the token interceptor — where `createDio`
/// registers it.
({
  Dio dio,
  _StatusAdapter retryAdapter,
  List<String> events,
  _RecordingSink sink,
})
_harness({
  required String? refreshedToken,
  int retryStatus = 401,
  bool isReporting = false,
  Object? refreshError,
}) {
  final events = <String>[];
  final retryAdapter = _StatusAdapter(retryStatus);
  final sink = _RecordingSink();

  final retryDio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = retryAdapter;

  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = _StatusAdapter(401)
    ..interceptors.add(
      TokenInterceptor(
        readAccessToken: () async => 'stale',
        refreshAccessToken: () async {
          events.add('refresh');

          if (refreshError != null) throw refreshError;

          return refreshedToken;
        },
        clearSession: () async => events.add('clear'),
        retryDio: retryDio,
      ),
    );

  if (isReporting) {
    dio.interceptors.add(ClientErrorInterceptor(sink));
  }

  return (dio: dio, retryAdapter: retryAdapter, events: events, sink: sink);
}

void main() {
  test(
    'a 401 that survives the refresh fails the request, keeps the session',
    () async {
      // A server-side failure that escapes its handler comes back as 401 (the
      // error dispatch is re-authorized), so a persistent 401 does NOT prove the
      // session is dead. Signing the user out here logged people out mid-session.
      final harness = _harness(refreshedToken: 'fresh');

      await expectLater(
        harness.dio.get<void>('/wallet/deposit-address'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            401,
          ),
        ),
      );

      expect(harness.retryAdapter.calls, 1, reason: 'retried exactly once');
      expect(harness.events, ['refresh']);
    },
  );

  // EG-710: the Wi-Fi blinking, or a deploy restarting the replicas, as the
  // access token expires used to sign the player out.
  test(
    'a refresh that could not reach the server fails the request, keeps the session',
    () async {
      final harness = _harness(
        refreshedToken: null,
        refreshError: const SessionRefreshUnavailable(),
      );

      await expectLater(
        harness.dio.get<void>('/wallet/balance'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            401,
          ),
        ),
      );

      expect(harness.retryAdapter.calls, 0);
      expect(harness.events, ['refresh']);
    },
  );

  test('a refresh that fails clears the session', () async {
    final harness = _harness(refreshedToken: null);

    await expectLater(
      harness.dio.get<void>('/wallet/balance'),
      throwsA(isA<DioException>()),
    );

    expect(harness.retryAdapter.calls, 0, reason: 'nothing to retry with');
    expect(harness.events, ['refresh', 'clear']);
  });

  /// The replay goes through a bare Dio, so its failure is only visible to
  /// the interceptors after this one — which is where the reporter must sit
  /// for a 5xx on the replay to be reported at all. The original 401 is a
  /// decision, not a defect, so exactly one report.
  test('a 5xx on the post-refresh replay is reported once', () async {
    final harness = _harness(
      refreshedToken: 'fresh',
      retryStatus: 500,
      isReporting: true,
    );

    await expectLater(
      harness.dio.get<void>('/wallet/balance'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'statusCode',
          500,
        ),
      ),
    );

    expect(harness.retryAdapter.calls, 1);
    expect(harness.sink.reports, hasLength(1));

    final report = harness.sink.reports.single;

    expect(report.httpStatus, 500);
    expect(report.source, 'GET /wallet/balance');
  });
}
