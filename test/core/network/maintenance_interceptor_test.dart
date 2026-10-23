import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';

/// Answers every request with a fixed status and body, so a test can drive the
/// interceptor without a live backend.
class _CannedAdapter implements HttpClientAdapter {
  _CannedAdapter({
    required this.statusCode,
    this.body = const {},
    this.error,
    this.page,
  });

  final int statusCode;
  final Map<String, dynamic> body;

  /// When set, the answer is this page served as `text/html` instead of the
  /// JSON body — an SPA fallback standing in for the API.
  final String? page;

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

    final html = page;

    return ResponseBody.fromString(
      html ?? jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [
          html == null ? Headers.jsonContentType : 'text/html; charset=utf-8',
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _RecordingReporter implements MaintenanceReporter {
  final List<String> events = [];

  @override
  void reportDeclared() => events.add('declared');

  @override
  void reportFailure() => events.add('failure');

  @override
  void reportSuccess() => events.add('success');
}

/// Fires one request through the interceptor and returns what it reported.
Future<List<String>> _run({
  required int statusCode,
  Map<String, dynamic> body = const {},
  DioExceptionType? error,
  String? page,
  String path = '/lobby',
}) async {
  final reporter = _RecordingReporter();

  // Registered in the order `createDio` registers them, so a rejected
  // response reaches the maintenance interceptor exactly as it does in the app.
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = _CannedAdapter(
      statusCode: statusCode,
      body: body,
      error: error,
      page: page,
    )
    ..interceptors.add(ContentTypeInterceptor())
    ..interceptors.add(MaintenanceInterceptor(reporter));

  try {
    await dio.get<dynamic>(path);
  } on DioException {
    // Every failing case here is expected to still surface to the caller.
  }

  return reporter.events;
}

void main() {
  group('a declared outage', () {
    test('is recognised by the code in the body, not the status', () async {
      expect(
        await _run(statusCode: 503, body: {'error': 'MAINTENANCE'}),
        contains('declared'),
      );
    });

    /// The regression test that matters most here. `APPEAL_NO_REVIEWERS` is a
    /// transient domain refusal that also arrives as a 503, and an interceptor
    /// keying off the bare status would wall the whole app off every time
    /// somebody tried to appeal at a busy moment.
    test('is NOT every 503 — the tribunal keeps its own', () async {
      final events = await _run(
        statusCode: 503,
        body: {'error': 'APPEAL_NO_REVIEWERS'},
      );

      expect(events, isNot(contains('declared')));
      expect(
        events,
        isNot(contains('failure')),
        reason: 'the server plainly answered, so it is not unreachable either',
      );
    });
  });

  group('reachability', () {
    test('a connection error counts against the platform', () async {
      expect(
        await _run(statusCode: 200, error: DioExceptionType.connectionError),
        contains('failure'),
      );
    });

    test('a timeout counts against the platform', () async {
      expect(
        await _run(statusCode: 200, error: DioExceptionType.receiveTimeout),
        contains('failure'),
      );
    });

    /// EG-369: an SPA fallback, a reverse proxy or a captive portal answering
    /// `/lobby` with a page is our API not answering at all, however cheerful
    /// the 200 — as absent as a timeout, and the wall should say so.
    test('a page where JSON should be counts against the platform', () async {
      expect(
        await _run(statusCode: 200, page: '<!DOCTYPE html><html></html>'),
        contains('failure'),
      );
    });

    test('and is never counted as the platform answering', () async {
      final events = await _run(
        statusCode: 200,
        page: '<!DOCTYPE html><html></html>',
      );

      expect(events, isNot(contains('success')));
    });

    test('a dead upstream counts against the platform', () async {
      expect(await _run(statusCode: 502), contains('failure'));
      expect(await _run(statusCode: 504), contains('failure'));
    });

    /// A 4xx is the application answering, however unhappily.
    test('a client error does not', () async {
      final events = await _run(statusCode: 404);

      expect(events, isNot(contains('failure')));
    });

    test('a 500 does not — that is a hiccup, not an absence', () async {
      expect(await _run(statusCode: 500), isNot(contains('failure')));
    });

    test('any answer at all clears the count', () async {
      expect(await _run(statusCode: 200), contains('success'));
    });
  });

  /// A probe that counted its own failures would arm the alarm it was sent to
  /// check, and one that counted its own successes would disarm the alarm that
  /// is still correctly ringing.
  group("the status endpoint's own traffic", () {
    test('is not counted when it fails', () async {
      final events = await _run(
        statusCode: 200,
        error: DioExceptionType.connectionError,
        path: '/maintenance/status',
      );

      expect(events, isEmpty);
    });

    test('is not counted when it succeeds', () async {
      final events = await _run(statusCode: 200, path: '/maintenance/status');

      expect(events, isEmpty);
    });
  });

  group('isDeclaredMaintenanceError', () {
    DioException failure(int status, Map<String, dynamic>? body) =>
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: '/x'),
            statusCode: status,
            data: body,
          ),
        );

    test('needs both the status and the code', () {
      expect(
        isDeclaredMaintenanceError(failure(503, {'error': 'MAINTENANCE'})),
        isTrue,
      );
      expect(
        isDeclaredMaintenanceError(failure(503, {'error': 'OTHER'})),
        isFalse,
      );
      expect(isDeclaredMaintenanceError(failure(503, null)), isFalse);
      expect(
        isDeclaredMaintenanceError(failure(500, {'error': 'MAINTENANCE'})),
        isFalse,
      );
    });
  });
}
