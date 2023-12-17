import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class TokenInterceptor extends Interceptor {
  TokenInterceptor(this._ref);

  final Ref _ref;

  @override
  Future onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final authController = _ref.read(authControllerProvider.notifier);
      final authRepo = _ref.read(authRepositoryProvider);

      authController.signOut();
      await authRepo.clearAccessToken();
    }

    super.onError(err, handler);
  }

  @override
  Future onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final authRepo = _ref.read(authRepositoryProvider);
    final accessToken = await authRepo.accessToken;

    options.headers[HttpHeaders.authorizationHeader] = 'Bearer $accessToken';

    super.onRequest(options, handler);
  }
}
