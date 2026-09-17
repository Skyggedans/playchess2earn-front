import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';

DioException _dio({
  int? status,
  Map<String, dynamic>? body,
  DioExceptionType type = .badResponse,
}) {
  final options = RequestOptions(path: '/lobby');

  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            data: body,
          ),
  );
}

/// Riverpod's own wrapper is only ever minted by a failed read, so a real
/// container is the honest way to get one.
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
  group('isExpectedClientError', () {
    /// The owner's line: 4xx is the server answering, not the server failing.
    test('any 4xx is expected', () {
      expect(isExpectedClientError(_dio(status: 400)), isTrue);
      expect(isExpectedClientError(_dio(status: 401)), isTrue);
      expect(isExpectedClientError(_dio(status: 404)), isTrue);
      expect(isExpectedClientError(_dio(status: 409)), isTrue);
      expect(isExpectedClientError(_dio(status: 499)), isTrue);
    });

    test('a 5xx is not', () {
      expect(isExpectedClientError(_dio(status: 500)), isFalse);
      expect(isExpectedClientError(_dio(status: 502)), isFalse);
      expect(isExpectedClientError(_dio(status: 503)), isFalse);
    });

    test('a declared outage is expected, a bare 503 is not', () {
      expect(
        isExpectedClientError(
          _dio(status: 503, body: {'error': 'MAINTENANCE'}),
        ),
        isTrue,
      );
      expect(
        isExpectedClientError(
          _dio(status: 503, body: {'error': 'APPEAL_NO_REVIEWERS'}),
        ),
        isFalse,
      );
    });

    test('a cancelled request is expected', () {
      expect(isExpectedClientError(_dio(type: .cancel)), isTrue);
    });

    test('a transport failure is not', () {
      expect(isExpectedClientError(_dio(type: .connectionError)), isFalse);
      expect(isExpectedClientError(_dio(type: .receiveTimeout)), isFalse);
      expect(isExpectedClientError(_dio(type: .unknown)), isFalse);
    });

    /// A STOMP ERROR frame is the server refusing a move or a message.
    test('a STOMP refusal is expected', () {
      expect(
        isExpectedClientError(StompException(StompErrorCode.unknown, 'no')),
        isTrue,
      );
    });

    test('an ordinary error is not', () {
      expect(isExpectedClientError(StateError('boom')), isFalse);
      expect(isExpectedClientError(const FormatException('x')), isFalse);
      expect(isExpectedClientError('a string'), isFalse);
    });

    /// A dependent provider sees the root failure wrapped; the verdict must
    /// not change with the depth of the wrapping.
    test('looks through a ProviderException', () {
      expect(isExpectedClientError(_wrapped(_dio(status: 404))), isTrue);
      expect(isExpectedClientError(_wrapped(_dio(status: 500))), isFalse);
      expect(isExpectedClientError(_wrapped(StateError('boom'))), isFalse);
    });

    test('looks through nested ProviderExceptions', () {
      final nested = _wrapped(_dio(status: 404), depth: 3);

      expect(nested.exception, isA<ProviderException>());
      expect(isExpectedClientError(nested), isTrue);
    });
  });

  group('unwrapProviderException', () {
    test('returns anything else untouched', () {
      final error = StateError('boom');

      expect(unwrapProviderException(error), same(error));
    });

    test('returns the root cause', () {
      final error = StateError('boom');

      expect(unwrapProviderException(_wrapped(error)), same(error));
      expect(unwrapProviderException(_wrapped(error, depth: 3)), same(error));
    });
  });
}
