import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/fingerprint.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';

class _Unknown {
  @override
  String toString() => 'something odd';
}

DioException _dio({
  int? status,
  Map<String, dynamic>? body,
  DioExceptionType type = .badResponse,
  String path = '/lobby',
  String method = 'GET',
  Object? error,
}) {
  final options = RequestOptions(path: path, method: method);

  return DioException(
    requestOptions: options,
    type: type,
    error: error,
    response: status == null
        ? null
        : Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            data: body,
          ),
  );
}

ProviderException _wrapped(Object error, {int depth = 1}) {
  final root = Provider<int>((ref) => throw error);

  final chain = Iterable<int>.generate(
    depth - 1,
  ).fold(root, (inner, _) => Provider<int>((ref) => ref.watch(inner)));

  final container = ProviderContainer(retry: (_, _) => null);

  addTearDown(container.dispose);

  try {
    container.read(chain);
  } on ProviderException catch (exception) {
    return exception;
  }

  fail('the provider did not fail');
}

void main() {
  group('ClientErrorReport.fromError', () {
    test('describes the error', () {
      final before = DateTime.now();
      final report = ClientErrorReport.fromError(
        .provider,
        StateError('boom'),
        StackTrace.current,
        source: 'lobbyProvider',
      );

      expect(report.kind, ClientErrorKind.provider);
      expect(report.message, 'Bad state: boom');
      expect(report.errorType, 'StateError');
      expect(report.source, 'lobbyProvider');
      expect(report.stackTrace, isNotEmpty);
      expect(report.httpMethod, isNull);
      expect(report.httpStatus, isNull);
      expect(report.route, isNull);
      expect(report.occurredAt.isBefore(before), isFalse);
      expect(
        report.fingerprint,
        clientErrorFingerprint(
          kind: .provider,
          message: 'Bad state: boom',
          source: 'lobbyProvider',
        ),
      );
    });

    test('has no stack when none was given', () {
      final report = ClientErrorReport.fromError(.uncaught, 'oops', null);

      expect(report.stackTrace, isNull);
      expect(report.message, 'oops');
    });

    /// A log record's own words come first: "Push registration failed" is
    /// what the reader needs, the exception text is the detail.
    test('puts a caller headline before the error text', () {
      final report = ClientErrorReport.fromError(
        .log,
        StateError('boom'),
        null,
        source: 'PushMessaging',
        message: 'Push registration failed',
      );

      expect(report.message, 'Push registration failed: Bad state: boom');
      expect(
        report.fingerprint,
        clientErrorFingerprint(
          kind: .log,
          message: 'Push registration failed: Bad state: boom',
        ),
      );
    });

    test('caps the message', () {
      final report = ClientErrorReport.fromError(.uncaught, 'x' * 5000, null);

      expect(report.message.length, ClientErrorReport.maxMessageLength);
    });

    test('never cuts a surrogate pair in half', () {
      final report = ClientErrorReport.fromError(
        .uncaught,
        '${'x' * (ClientErrorReport.maxMessageLength - 1)}\u{1F600}y',
        null,
      );

      expect(report.message.length, ClientErrorReport.maxMessageLength - 1);
      expect(report.message.endsWith('x'), isTrue);
    });

    test('keeps the first thirty stack lines', () {
      final stack = StackTrace.fromString(
        Iterable<int>.generate(60).map((i) => '#$i frame').join('\n'),
      );

      final report = ClientErrorReport.fromError(.uncaught, 'x', stack);
      final lines = report.stackTrace!.split('\n');

      expect(lines, hasLength(ClientErrorReport.maxStackTraceLines));
      expect(lines.first, '#0 frame');
      expect(lines.last, '#29 frame');
    });

    test('caps the stack', () {
      final stack = StackTrace.fromString(
        Iterable<int>.generate(30).map((i) => '#$i ${'f' * 300}').join('\n'),
      );

      final report = ClientErrorReport.fromError(.uncaught, 'x', stack);

      expect(report.stackTrace!.length, ClientErrorReport.maxStackTraceLength);
    });

    test('drops an empty stack', () {
      final report = ClientErrorReport.fromError(
        .uncaught,
        'x',
        StackTrace.empty,
      );

      expect(report.stackTrace, isNull);
    });

    test('caps the source', () {
      final report = ClientErrorReport.fromError(
        .log,
        'x',
        null,
        source: 's' * 600,
      );

      expect(report.source!.length, ClientErrorReport.maxSourceLength);
    });

    /// `runtimeType` is minified in a release build; the types the app throws
    /// on purpose are named by hand so the column stays readable.
    test('names the known error types explicitly', () {
      String typeOf(Object error) =>
          ClientErrorReport.fromError(.uncaught, error, null).errorType!;

      expect(typeOf(StateError('x')), 'StateError');
      expect(typeOf(ArgumentError('x')), 'ArgumentError');
      expect(typeOf(RangeError.range(5, 0, 1)), 'RangeError');
      expect(typeOf(IndexError.withLength(5, 1)), 'RangeError');
      expect(typeOf(AssertionError('x')), 'AssertionError');
      expect(typeOf(FlutterError('x')), 'FlutterError');
      expect(typeOf(UnsupportedError('x')), 'UnsupportedError');
      expect(typeOf(UnimplementedError('x')), 'UnimplementedError');
      expect(
        typeOf(ConcurrentModificationError()),
        'ConcurrentModificationError',
      );
      expect(typeOf(const FormatException('x')), 'FormatException');
      expect(typeOf(TimeoutException('x')), 'TimeoutException');
      expect(typeOf(PlatformException(code: 'x')), 'PlatformException');
      expect(
        typeOf(StompException(StompErrorCode.unknown, 'x')),
        'StompException',
      );
      expect(typeOf(_dio(status: 500)), 'badResponse');
      expect(typeOf(_dio(type: .connectionError)), 'connectionError');
    });

    /// A STOMP drop is reported with its reason as the error; "String" in the
    /// type column tells an admin nothing.
    test('a plain string has no error type', () {
      final report = ClientErrorReport.fromError(.realtime, 'closed', null);

      expect(report.errorType, isNull);
      expect(report.message, 'closed');
    });

    test('falls back to the runtime type', () {
      final report = ClientErrorReport.fromError(.uncaught, _Unknown(), null);

      expect(report.errorType, '_Unknown');
      expect(report.message, 'something odd');
    });

    test('a FlutterError keeps its diagnostics headline first', () {
      final report = ClientErrorReport.fromError(
        .flutter,
        FlutterError('RenderFlex overflowed by 42 pixels.\nThe relevant part'),
        null,
        source: 'rendering library',
      );

      expect(report.message, startsWith('RenderFlex overflowed by 42 pixels.'));
      expect(report.source, 'rendering library');
    });

    /// A `FormatException` caught anywhere quotes its `source` in `toString`;
    /// a log or provider report keeps only the words.
    test('a FormatException is described without its source', () {
      final report = ClientErrorReport.fromError(
        .log,
        const FormatException('Unexpected end of input', '{"secret":"x"', 13),
        null,
      );

      expect(report.message, 'FormatException: Unexpected end of input');
      expect(report.errorType, 'FormatException');
    });

    test('a FormatException without words is just its name', () {
      final report = ClientErrorReport.fromError(
        .log,
        const FormatException(),
        null,
      );

      expect(report.message, 'FormatException');
    });

    /// `Instance of 'StompException'` says nothing; the code does.
    test('a STOMP refusal is described by its code', () {
      final report = ClientErrorReport.fromError(
        .realtime,
        StompException(StompErrorCode.unknown, 'denied'),
        null,
        source: 'stomp',
      );

      expect(report.message, 'STOMP unknown: denied');
      expect(report.errorType, 'StompException');
    });

    /// A dependent provider fails with riverpod's wrapper around the root
    /// cause; the report has to describe the root cause and carry its stack.
    test('unwraps a ProviderException', () {
      final cause = StateError('boom');
      final report = ClientErrorReport.fromError(
        .provider,
        _wrapped(cause),
        StackTrace.fromString('#0 dependent'),
        source: 'dependentProvider',
      );

      expect(report.message, 'Bad state: boom');
      expect(report.errorType, 'StateError');
      expect(report.stackTrace, isNot(contains('dependent')));
    });

    test('unwraps nested ProviderExceptions', () {
      final report = ClientErrorReport.fromError(
        .provider,
        _wrapped(StateError('boom'), depth: 3),
        null,
      );

      expect(report.message, 'Bad state: boom');
      expect(report.errorType, 'StateError');
    });

    test('a transport failure carries its HTTP details whatever the kind', () {
      final report = ClientErrorReport.fromError(
        .log,
        _dio(status: 500, path: '/user/42/ratings', method: 'PUT'),
        null,
        source: 'PushMessaging',
        message: 'Push registration failed',
      );

      expect(report.kind, ClientErrorKind.log);
      expect(report.message, 'Push registration failed: HTTP 500');
      expect(report.errorType, 'badResponse');
      expect(report.httpMethod, 'PUT');
      expect(report.httpStatus, 500);
      expect(report.source, 'PushMessaging');
    });

    test('a transport failure without a source names the request', () {
      final report = ClientErrorReport.fromError(
        .realtime,
        _dio(status: 502, path: '/user/42/ratings'),
        null,
      );

      expect(report.source, 'GET /user/{id}/ratings');
    });
  });

  group('ClientErrorReport.fromDio', () {
    test('describes a server failure', () {
      final report = ClientErrorReport.fromDio(
        _dio(status: 500, path: '/user/42/ratings?x=1'),
      );

      expect(report.kind, ClientErrorKind.network);
      expect(report.message, 'HTTP 500');
      expect(report.errorType, 'badResponse');
      expect(report.source, 'GET /user/{id}/ratings');
      expect(report.httpMethod, 'GET');
      expect(report.httpStatus, 500);
      expect(report.stackTrace, isNotNull);
      expect(
        report.fingerprint,
        clientErrorFingerprint(
          kind: .network,
          message: 'HTTP 500',
          source: 'GET /user/{id}/ratings',
        ),
      );
    });

    /// The server's own code is the one word that says what it refused.
    test('names the server error code', () {
      final report = ClientErrorReport.fromDio(
        _dio(status: 503, body: {'error': 'APPEAL_NO_REVIEWERS'}),
      );

      expect(report.message, 'HTTP 503 APPEAL_NO_REVIEWERS');
    });

    test('describes a transport failure by its type', () {
      expect(
        ClientErrorReport.fromDio(_dio(type: .connectionError)).message,
        'Connection error',
      );
      expect(
        ClientErrorReport.fromDio(_dio(type: .connectionTimeout)).message,
        'Connection timed out',
      );
      expect(
        ClientErrorReport.fromDio(_dio(type: .sendTimeout)).message,
        'Send timed out',
      );
      expect(
        ClientErrorReport.fromDio(_dio(type: .receiveTimeout)).message,
        'Receive timed out',
      );
      expect(
        ClientErrorReport.fromDio(_dio(type: .badCertificate)).message,
        'Certificate not approved',
      );
      expect(
        ClientErrorReport.fromDio(_dio(type: .cancel)).message,
        'Request cancelled',
      );
    });

    /// `unknown` is where a broken JSON body lands; its cause is the message.
    test('an unknown failure carries its cause', () {
      final report = ClientErrorReport.fromDio(
        _dio(type: .unknown, error: const FormatException('bad json')),
      );

      expect(report.message, 'Transport failure: FormatException: bad json');
      expect(report.httpStatus, isNull);
    });

    /// `FormatException.toString()` quotes an excerpt of its `source` — the
    /// response body, when the body is what failed to parse.
    test('an unparsable body is not quoted', () {
      final report = ClientErrorReport.fromDio(
        _dio(
          type: .unknown,
          error: const FormatException(
            'Unexpected character',
            '{"email":"someone@example.com","token":"s3cr3t"}',
            8,
          ),
        ),
      );

      expect(
        report.message,
        'Transport failure: FormatException: Unexpected character',
      );
    });

    test('has the same fingerprint for two hits of one endpoint', () {
      final a = ClientErrorReport.fromDio(_dio(status: 500, path: '/user/1'));
      final b = ClientErrorReport.fromDio(_dio(status: 500, path: '/user/2'));

      expect(a.fingerprint, b.fingerprint);
    });
  });

  test('copyWith sets the route the reporter adds later', () {
    final report = ClientErrorReport.fromError(.uncaught, 'x', null);

    expect(report.copyWith(route: '/game/:id').route, '/game/:id');
  });
}
