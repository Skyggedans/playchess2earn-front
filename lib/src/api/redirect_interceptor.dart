import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RedirectInterceptor extends Interceptor {
  RedirectInterceptor(this.ref);

  final Ref ref;

  static const _exceptions = ['/auth/login'];

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_exceptions.any(options.path.startsWith)) {
      options.followRedirects = true;
    }

    super.onRequest(options, handler);
  }
}
