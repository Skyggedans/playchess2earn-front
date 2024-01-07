import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker/talker.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';

part 'api_provider.g.dart';

@riverpod
RestClient restClient(
  RestClientRef ref, {
  bool authorized = false,
}) {
  final dio = Dio(
    BaseOptions(
      headers: {
        HttpHeaders.acceptHeader: 'application/json',
        HttpHeaders.contentTypeHeader: 'application/json',
      },
      followRedirects: false,
      maxRedirects: 0,
      validateStatus: (status) {
        return (status ?? 0) >= 200 && (status ?? 0) < 400;
      },
    ),
  );

  dio.interceptors.add(RedirectInterceptor(ref));

  if (authorized) {
    dio.interceptors.add(TokenInterceptor(ref));
  }

  // if (!kIsWeb) {
  //   final cookieRepo = ref.watch(cookieRepositoryProvider);

  //   dio.interceptors.add(
  //     CookieManager(
  //       PersistCookieJar(
  //         ignoreExpires: true,
  //         storage: cookieRepo,
  //       ),
  //     ),
  //   );
  // }

  if (kDebugMode) {
    final talker = Talker(
      settings: TalkerSettings(
        enabled: true,
        useHistory: true,
        maxHistoryItems: 100,
        useConsoleLogs: true,
      ),
      logger: TalkerLogger(
        output: (message) =>
            message.split('\n').forEach((v) => stdout.writeln(v)),
      ),
    );

    dio.interceptors.add(
      TalkerDioLogger(
        talker: talker,
        settings: const TalkerDioLoggerSettings(
          printRequestHeaders: true,
          printResponseHeaders: true,
          printResponseMessage: true,
        ),
      ),
    );
  }

  return RestClient(dio, baseUrl: AppConfig.baseurl);
}
