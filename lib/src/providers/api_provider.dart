import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/api/token_interceptor.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:dio/dio.dart';

part 'api_provider.g.dart';

@riverpod
RestClient restClient(RestClientRef ref) {
  final dio = Dio(
    BaseOptions(
      headers: {
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(TokenInterceptor(ref));

  return RestClient(dio);
}
