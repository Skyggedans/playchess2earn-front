import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class TokenInterceptor extends Interceptor {
  TokenInterceptor(this.ref);

  final Ref ref;

  final _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.baseurl,
    ),
  );

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == HttpStatus.unauthorized) {
      final authController = ref.read(authControllerProvider.notifier);
      final requestOptions = err.response?.requestOptions;

      if (requestOptions?.headers['Retry-Count'] == 1) {
        await authController.signOut();

        super.onError(err, handler);
      }

      requestOptions?.headers['Retry-Count'] = 1;

      await ref.read(accessTokenStateProvider.notifier).refreshTokens();

      final accessTokenState = ref.read(accessTokenStateProvider);

      if (!accessTokenState.hasError &&
          accessTokenState.hasValue &&
          accessTokenState.value != null) {
        handler.resolve(await _retryWithToken(
          requestOptions!,
          accessTokenState.value!,
        ));
      } else {
        await authController.signOut();
      }

      return;
    }

    super.onError(err, handler);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final tokenRepo = ref.read(tokenRepositoryProvider);
    final accessToken = await tokenRepo.accessToken;

    options.headers[HttpHeaders.authorizationHeader] = 'Bearer $accessToken';

    super.onRequest(options, handler);
  }

  Future<RefreshTokenResponse> _refreshToken(
    String accessToken,
    String refreshToken,
  ) async {
    return await RestClient(
      _dio,
      baseUrl: AppConfig.baseurl,
    ).refreshToken(
      request: RefreshTokenRequest(
        accessToken: accessToken,
        refreshToken: refreshToken,
      ),
    );
  }

  Future<Response<dynamic>> _retryWithToken(
    RequestOptions requestOptions,
    String token,
  ) async {
    final options = Options(
      method: requestOptions.method,
      headers: {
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
