import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';

DioException _failure(Object? data) {
  final request = RequestOptions(path: '/tournaments');

  return DioException(
    requestOptions: request,
    response: Response<dynamic>(
      requestOptions: request,
      statusCode: 400,
      data: data,
    ),
  );
}

void main() {
  group('apiErrorMessageOf', () {
    test('reads the sentence the server sent beside the code', () {
      final error = _failure(<String, dynamic>{
        'error': 'SPONSOR_BOOST_ABOVE_MAX',
        'message': 'NORDWING cannot contribute more than 1000 to one event',
      });

      expect(
        apiErrorMessageOf(error),
        'NORDWING cannot contribute more than 1000 to one event',
      );
      expect(apiErrorCodeOf(error), 'SPONSOR_BOOST_ABOVE_MAX');
    });

    test('an uncoded refusal still has its sentence', () {
      expect(
        apiErrorMessageOf(_failure(<String, dynamic>{'message': 'x'})),
        'x',
      );
    });

    test('nothing to read is null, not a crash', () {
      expect(apiErrorMessageOf(_failure(null)), isNull);
      expect(apiErrorMessageOf(_failure('<html>')), isNull);
      expect(apiErrorMessageOf(_failure(<String, dynamic>{})), isNull);
      expect(apiErrorMessageOf(Exception('offline')), isNull);
    });
  });
}
