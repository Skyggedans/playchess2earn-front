import 'dart:io';

import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';

typedef ReadAccessToken = Future<String?> Function();
typedef RefreshAccessToken = Future<String?> Function();
typedef ClearSession = Future<void> Function();

class TokenInterceptor extends Interceptor {
  TokenInterceptor({
    required ReadAccessToken readAccessToken,
    required RefreshAccessToken refreshAccessToken,
    required ClearSession clearSession,
  }) : _readAccessToken = readAccessToken,
       _refreshAccessToken = refreshAccessToken,
       _clearSession = clearSession;

  static const _retryHeader = 'Retry-Count';

  final ReadAccessToken _readAccessToken;
  final RefreshAccessToken _refreshAccessToken;
  final ClearSession _clearSession;
  final _dio = Dio(BaseOptions(baseUrl: AppConfig.baseurl));

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != HttpStatus.unauthorized) {
      handler.next(err);
      return;
    }

    final requestOptions = err.requestOptions;

    if (requestOptions.headers[_retryHeader] == 1) {
      await _clearSession();
      handler.next(err);
      return;
    }

    requestOptions.headers[_retryHeader] = 1;

    final accessToken = await _refreshAccessToken();

    if (accessToken == null) {
      await _clearSession();
      handler.next(err);
      return;
    }

    handler.resolve(await _retryWithToken(requestOptions, accessToken));
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final accessToken = await _readAccessToken();

    if (accessToken != null) {
      options.headers[HttpHeaders.authorizationHeader] = 'Bearer $accessToken';
    }

    handler.next(options);
  }

  Future<Response<dynamic>> _retryWithToken(
    RequestOptions requestOptions,
    String token,
  ) async {
    final options = Options(
      method: requestOptions.method,
      headers: {
        ...requestOptions.headers,
        HttpHeaders.authorizationHeader: 'Bearer $token',
      },
    );

    return _dio.request<dynamic>(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
    );
  }
}
