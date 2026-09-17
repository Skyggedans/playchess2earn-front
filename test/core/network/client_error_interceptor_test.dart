import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/client_error_interceptor.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';

/// Answers every request with a fixed status and body, so a test can drive the
/// interceptor without a live backend.
class _CannedAdapter implements HttpClientAdapter {
  _CannedAdapter({required this.statusCode, this.body = const {}, this.error});

  final int statusCode;
  final Map<String, dynamic> body;

  /// When set, the request fails at the transport layer instead of answering.
  final DioExceptionType? error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final type = error;

    if (type != null) {
      throw DioException(requestOptions: options, type: type);
    }

    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// Fires one request through the interceptor and returns what it reported,
/// checking on the way that the failure still reached the caller.
Future<List<ClientErrorReport>> _run({
  required int statusCode,
  Map<String, dynamic> body = const {},
  DioExceptionType? error,
  String path = '/lobby',
}) async {
  final sink = _RecordingSink();

  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = _CannedAdapter(
      statusCode: statusCode,
      body: body,
      error: error,
    )
    ..interceptors.add(ClientErrorInterceptor(sink));

  await expectLater(dio.get<dynamic>(path), throwsA(isA<DioException>()));

  return sink.reports;
}

void main() {
  group('a transport failure', () {
    test('a 500 is reported with the request and the status', () async {
      final reports = await _run(statusCode: 500);

      expect(reports, hasLength(1));

      final report = reports.single;

      expect(report.kind, ClientErrorKind.network);
      expect(report.message, 'HTTP 500');
      expect(report.errorType, 'badResponse');
      expect(report.httpMethod, 'GET');
      expect(report.httpStatus, 500);
      expect(report.source, 'GET /lobby');
    });

    test('a connection error is reported', () async {
      final reports = await _run(statusCode: 200, error: .connectionError);

      expect(reports, hasLength(1));
      expect(reports.single.message, 'Connection error');
      expect(reports.single.errorType, 'connectionError');
      expect(reports.single.httpStatus, isNull);
    });

    test('a timeout is reported', () async {
      final reports = await _run(statusCode: 200, error: .receiveTimeout);

      expect(reports, hasLength(1));
      expect(reports.single.message, 'Receive timed out');
    });

    /// A source that kept the id would give every user their own fingerprint
    /// for one broken endpoint — and store who looked at whom.
    test('the source is the redacted path', () async {
      final reports = await _run(statusCode: 500, path: '/user/42/ratings');

      expect(reports.single.source, 'GET /user/{id}/ratings');
    });

    test('an application error code rides along in the message', () async {
      final reports = await _run(
        statusCode: 503,
        body: {'error': 'APPEAL_NO_REVIEWERS'},
      );

      expect(reports.single.message, 'HTTP 503 APPEAL_NO_REVIEWERS');
    });
  });

  group('the platform answering', () {
    test('a 404 is not reported', () async {
      expect(await _run(statusCode: 404), isEmpty);
    });

    test('a 401 is not reported', () async {
      expect(await _run(statusCode: 401), isEmpty);
    });

    test('a cancelled request is not reported', () async {
      expect(await _run(statusCode: 200, error: .cancel), isEmpty);
    });

    test('a declared outage is not reported', () async {
      expect(
        await _run(statusCode: 503, body: {'error': 'MAINTENANCE'}),
        isEmpty,
      );
    });
  });

  /// The report client is a bare Dio, so this never fires in the app — but a
  /// reporter that could feed itself is the one way to turn an outage into a
  /// storm, and belt-and-braces is cheap.
  test('a failed report is never itself reported', () async {
    expect(await _run(statusCode: 500, path: '/client-errors'), isEmpty);
  });

  group('createDio', () {
    /// `TokenInterceptor` replays a 401 through its own bare Dio and hands a
    /// failed replay on with `handler.next`, which only the interceptors after
    /// it ever see. Registered before it, a 5xx on the replay would be lost.
    test('registers it after every caller interceptor', () {
      final sink = _RecordingSink();
      final marker = Interceptor();

      final container = ProviderContainer(
        overrides: [clientErrorSinkProvider.overrideWithValue(sink)],
      );

      addTearDown(container.dispose);

      final dio = container.read(
        Provider((ref) => createDio(ref, interceptors: [marker])),
      );

      final interceptors = dio.interceptors;
      final ours = interceptors.indexWhere((i) => i is ClientErrorInterceptor);

      expect(ours, greaterThan(interceptors.indexOf(marker)));
    });

    test('reports through the container sink', () async {
      final sink = _RecordingSink();

      final container = ProviderContainer(
        overrides: [clientErrorSinkProvider.overrideWithValue(sink)],
      );

      addTearDown(container.dispose);

      final dio = container.read(Provider((ref) => createDio(ref)))
        ..options.baseUrl = 'http://test.local'
        ..httpClientAdapter = _CannedAdapter(statusCode: 502);

      await expectLater(
        dio.get<dynamic>('/players'),
        throwsA(isA<DioException>()),
      );

      expect(sink.reports, hasLength(1));
      expect(sink.reports.single.source, 'GET /players');
    });
  });
}
