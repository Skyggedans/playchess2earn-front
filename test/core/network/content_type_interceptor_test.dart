import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';

/// The static SPA server of EG-369 in miniature: answers whatever it is asked
/// with one canned body and content type, so a test can drive the interceptor
/// without a live backend.
class _CannedAdapter implements HttpClientAdapter {
  _CannedAdapter({
    required this.body,
    required this.contentType,
    this.statusCode = 200,
  });

  final String body;

  /// Null means no `Content-Type` header at all, as on a 204.
  final String? contentType;

  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final type = contentType;

    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        if (type != null) Headers.contentTypeHeader: [type],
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

const _page =
    '<!DOCTYPE html><html><head><title>PlayChess2Earn</title></head>'
    '<body><div id="app"></div></body></html>';

/// Fires one request through the interceptor and hands back what the caller
/// got: either the response, or the [DioException] that replaced it.
Future<Object?> _run({
  String body = '{"content":[]}',
  String? contentType = Headers.jsonContentType,
  int statusCode = 200,
  ResponseType responseType = ResponseType.json,
  String path = '/lobby',
}) async {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = _CannedAdapter(
      body: body,
      contentType: contentType,
      statusCode: statusCode,
    )
    ..interceptors.add(ContentTypeInterceptor());

  try {
    return await dio.get<dynamic>(
      path,
      options: Options(responseType: responseType),
    );
  } on DioException catch (error) {
    return error;
  }
}

void main() {
  group('a page where JSON should be', () {
    test('fails the request instead of being handed on to be parsed', () async {
      final result = await _run(body: _page, contentType: 'text/html');

      expect(result, isA<DioException>());
      expect(isHtmlResponseError(result as DioException), isTrue);
    });

    test('is caught whatever the charset says', () async {
      final result = await _run(
        body: _page,
        contentType: 'text/html; charset=utf-8',
      );

      expect(result, isA<DioException>());
      expect(isHtmlResponseError(result as DioException), isTrue);
    });

    test('says what came back, and from where', () async {
      final result =
          await _run(body: _page, contentType: 'text/html') as DioException;

      expect(result.message, contains('text/html'));
      expect(result.message, contains('/lobby'));
    });

    /// The report the client-error pipeline sends has to be able to describe
    /// it, and `ClientErrorReport.fromDio` reads the response off the error.
    test('keeps the response it refused, status and all', () async {
      final result =
          await _run(body: _page, contentType: 'text/html') as DioException;

      expect(result.type, DioExceptionType.badResponse);
      expect(result.response?.statusCode, 200);
    });
  });

  group('everything else is left alone', () {
    test('a JSON answer passes through', () async {
      final result = await _run();

      expect(result, isA<Response<dynamic>>());
      expect((result as Response<dynamic>).data, {'content': <dynamic>[]});
    });

    test('a charset on a JSON answer is not a different type', () async {
      final result = await _run(contentType: 'application/json; charset=utf-8');

      expect(result, isA<Response<dynamic>>());
    });

    test('an answer with no content type at all passes', () async {
      final result = await _run(body: '', contentType: null, statusCode: 204);

      expect(result, isA<Response<dynamic>>());
    });

    /// The PGN, recording and spreadsheet endpoints ask for text on purpose
    /// (`@DioResponseType(ResponseType.plain)`); the guard is about getting
    /// something other than what the caller asked for, not about HTML as such.
    test('a download that asked for text keeps whatever it gets', () async {
      final result = await _run(
        body: _page,
        contentType: 'text/html',
        responseType: ResponseType.plain,
      );

      expect(result, isA<Response<dynamic>>());
    });
  });

  group('createDio', () {
    Dio appClient(ClientErrorSink sink) {
      final container = ProviderContainer(
        overrides: [clientErrorSinkProvider.overrideWithValue(sink)],
      );

      addTearDown(container.dispose);

      return container.read(Provider((ref) => createDio(ref)));
    }

    /// Ahead of the outage watch on purpose: a page is the platform not
    /// answering, and the interceptor that counts reachability has to hear
    /// about it — as an error, not as the success the 200 pretends to be.
    test('registers the guard ahead of the outage watch', () {
      final interceptors = appClient(_RecordingSink()).interceptors;

      expect(
        interceptors.indexWhere((i) => i is ContentTypeInterceptor),
        lessThan(interceptors.indexWhere((i) => i is MaintenanceInterceptor)),
      );
    });

    /// The rejection is handed to the interceptors after it
    /// (`callFollowingErrorInterceptor`), so a deploy serving pages where the
    /// API should be reports itself instead of being swallowed as a success.
    test('an HTML answer reaches the client-error sink', () async {
      final sink = _RecordingSink();

      final dio = appClient(sink)
        ..options.baseUrl = 'http://test.local'
        ..httpClientAdapter = _CannedAdapter(
          body: _page,
          contentType: 'text/html',
        );

      await expectLater(
        dio.get<dynamic>('/lobby'),
        throwsA(isA<DioException>()),
      );

      expect(sink.reports.map((r) => r.source), ['GET /lobby']);
    });
  });

  group('isHtmlResponseError', () {
    test('is false for every other failure', () {
      final options = RequestOptions(path: '/lobby');

      expect(
        isHtmlResponseError(
          DioException(requestOptions: options, type: .connectionError),
        ),
        isFalse,
      );
      expect(
        isHtmlResponseError(
          DioException(
            requestOptions: options,
            response: Response<dynamic>(
              requestOptions: options,
              statusCode: 500,
            ),
          ),
        ),
        isFalse,
      );
    });
  });
}
