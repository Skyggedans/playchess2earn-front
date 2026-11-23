import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/data/api/analysis_api.dart';
import 'package:playchess2earn/src/features/analysis/data/datasources/analysis_remote_datasource.dart';

/// The recap is written by Claude on its first read, which took 22 s on the
/// stand for a 30-move game (EG-795): the client's 30 s default leaves almost
/// no room, and a longer game would come back FAILED although the server was
/// still writing it.
void main() {
  test(
    'the recap request must wait for the writer, not the 30 s default',
    () async {
      RequestOptions? sent;

      final dio = Dio(BaseOptions(receiveTimeout: const Duration(seconds: 30)))
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              sent = options;
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'status': 'READY', 'text': 'recap'},
                ),
              );
            },
          ),
        );

      await AnalysisRemoteDataSource(
        AnalysisApi(dio),
      ).getNarrative('g1', 1, 'en');

      expect(
        sent?.receiveTimeout,
        greaterThanOrEqualTo(const Duration(seconds: 90)),
      );
    },
  );
}
