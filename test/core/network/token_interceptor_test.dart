import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/session/token_interceptor.dart';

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

({Dio dio, _StatusAdapter retryAdapter, List<String> events}) _harness({
  required String? refreshedToken,
}) {
  final events = <String>[];
  final retryAdapter = _StatusAdapter(401);

  final retryDio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = retryAdapter;

  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = _StatusAdapter(401)
    ..interceptors.add(
      TokenInterceptor(
        readAccessToken: () async => 'stale',
        refreshAccessToken: () async {
          events.add('refresh');

          return refreshedToken;
        },
        clearSession: () async => events.add('clear'),
        retryDio: retryDio,
      ),
    );

  return (dio: dio, retryAdapter: retryAdapter, events: events);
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

  test('a refresh that fails clears the session', () async {
    final harness = _harness(refreshedToken: null);

    await expectLater(
      harness.dio.get<void>('/wallet/balance'),
      throwsA(isA<DioException>()),
    );

    expect(harness.retryAdapter.calls, 0, reason: 'nothing to retry with');
    expect(harness.events, ['refresh', 'clear']);
  });
}
