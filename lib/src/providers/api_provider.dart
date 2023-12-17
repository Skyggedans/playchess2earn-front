import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/providers/cookie_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'api_provider.g.dart';

@riverpod
RestClient restClient(
  RestClientRef ref, {
  bool authorized = false,
}) {
  final dio = Dio(
    BaseOptions(
      headers: {
        HttpHeaders.contentTypeHeader: 'application/json',
      },
    ),
  );

  if (authorized) {
    dio.interceptors.add(TokenInterceptor(ref));
  }

  if (!kIsWeb) {
    final cookieRepo = ref.watch(cookieRepositoryProvider);

    dio.interceptors.add(
      CookieManager(
        PersistCookieJar(
          ignoreExpires: true,
          storage: cookieRepo,
        ),
      ),
    );
  }

  return RestClient(dio);
}
