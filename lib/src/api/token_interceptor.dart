import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class TokenInterceptor extends Interceptor {
  TokenInterceptor(this.ref);

  final Ref ref;

  @override
  Future onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final authController = ref.read(authControllerProvider.notifier);
      final authRepository = ref.read(authRepositoryProvider);

      authController.signOut();
      await authRepository.clearAccessToken();
    }

    super.onError(err, handler);
  }

  @override
  Future onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final authRepository = ref.read(authRepositoryProvider);
    final accessToken = await authRepository.getAccessToken();

    options.headers[HttpHeaders.authorizationHeader] = 'Bearer $accessToken';

    super.onRequest(options, handler);
  }
}
