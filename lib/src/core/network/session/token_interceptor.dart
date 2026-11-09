import 'dart:io';

import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';

typedef ReadAccessToken = Future<String?> Function();
typedef RefreshAccessToken = Future<String?> Function();
typedef ClearSession = Future<void> Function();

class TokenInterceptor extends Interceptor {
  TokenInterceptor({
    required this._readAccessToken,
    required this._refreshAccessToken,
    required this._clearSession,
    Dio? retryDio,
  }) : _dio =
           retryDio ??
           // The replay client is built here rather than taken from
           // `createDio`, so it carries none of its interceptors — but a page
           // where JSON should be would otherwise be resolved to the caller as
           // a successful replay (EG-369), so it carries that one guard.
           (Dio(
             BaseOptions(
               baseUrl: AppConfig.baseurl,
               connectTimeout: requestConnectTimeout,
               receiveTimeout: requestReceiveTimeout,
               sendTimeout: requestSendTimeout,
             ),
           )..interceptors.add(ContentTypeInterceptor()));

  static const _retryHeader = 'Retry-Count';

  final ReadAccessToken _readAccessToken;
  final RefreshAccessToken _refreshAccessToken;
  final ClearSession _clearSession;

  /// Replays the request with the refreshed token. Injectable so tests can drive
  /// the retry without a live backend.
  final Dio _dio;

  /// Holds the in-flight refresh so concurrent 401s share a single token
  /// refresh instead of each firing its own (which would race and invalidate
  /// each other's tokens).
  Future<String?>? _refresh;

  Future<String?> _refreshOnce() {
    return _refresh ??= _refreshAccessToken().whenComplete(() {
      _refresh = null;
    });
  }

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

    final String? accessToken;

    try {
      accessToken = await _refreshOnce();
    } on Object {
      // The refresh never reached a verdict (EG-710): the session may well be
      // alive, so only this request fails.
      handler.next(err);

      return;
    }

    if (accessToken == null) {
      await _clearSession();
      handler.next(err);
      return;
    }

    try {
      handler.resolve(await _retryWithToken(requestOptions, accessToken));
    } on DioException catch (retryError) {
      // Deliberately NOT clearing the session here. A 401 on the retry does not
      // prove the session is dead: a server-side failure that escapes its
      // handler re-dispatches to the error page, which a catch-all "requires
      // auth" rule answers with 401 — a bad request coming back as "signed
      // out". Signing the user out on that is destructive and wrong. The refresh
      // above succeeded, so the session is live; let the request fail like any
      // other error. Only a refresh that itself fails clears the session, and
      // the retry header keeps a single request from looping.
      handler.next(retryError);
    }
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
