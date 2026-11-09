import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/client_error_interceptor.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';
import 'package:playchess2earn/src/core/network/api/redirect_interceptor.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';

part 'api.g.dart';

@riverpod
Dio dio(Ref ref) => createDio(ref);

/// Where [MaintenanceInterceptor] reports what it saw.
///
/// Silent by default and overridden in `main()` with the maintenance feature's
/// notifier — the same shape as `sessionGatewayProvider`, so the network layer
/// never imports a feature. A widget test that has no opinion about outages gets
/// the silent one, which is the right answer for it.
@Riverpod(keepAlive: true)
MaintenanceReporter maintenanceReporter(Ref ref) =>
    const _SilentMaintenanceReporter();

class _SilentMaintenanceReporter implements MaintenanceReporter {
  const _SilentMaintenanceReporter();

  @override
  void reportDeclared() {}

  @override
  void reportFailure() {}

  @override
  void reportSuccess() {}
}

const requestConnectTimeout = Duration(seconds: 15);
const requestReceiveTimeout = Duration(seconds: 30);
const requestSendTimeout = Duration(seconds: 60);

Dio createDio(Ref ref, {Iterable<Interceptor> interceptors = const []}) {
  final dio = Dio(
    BaseOptions(
      headers: {
        HttpHeaders.acceptHeader: 'application/json',
        HttpHeaders.contentTypeHeader: 'application/json',
      },
      followRedirects: false,
      maxRedirects: 0,
      // Every request has a deadline (EG-711): a server that accepts the
      // connection and never answers left its screen spinning for good. Send
      // is the longest, for the KYC documents and avatars that are uploads.
      connectTimeout: requestConnectTimeout,
      receiveTimeout: requestReceiveTimeout,
      sendTimeout: requestSendTimeout,
      validateStatus: (status) {
        return (status ?? 0) >= 200 && (status ?? 0) < 400;
      },
    ),
  );

  dio.interceptors.add(RedirectInterceptor(ref));
  // Ahead of the outage watch, which counts a page where JSON should be
  // against the platform: an answer we cannot read is the API not answering
  // (EG-369).
  dio.interceptors.add(ContentTypeInterceptor());
  // Registered here rather than per-caller so it sees traffic from BOTH the
  // plain and the authorized client: an outage is not something a feature opts
  // into noticing.
  dio.interceptors.add(
    MaintenanceInterceptor(ref.read(maintenanceReporterProvider)),
  );
  dio.interceptors.addAll(interceptors);
  // Last on purpose: a caller's TokenInterceptor hands a failed post-refresh
  // replay on with `handler.next`, which only the interceptors after it see.
  dio.interceptors.add(
    ClientErrorInterceptor(ref.read(clientErrorSinkProvider)),
  );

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
    final talker = ref.read(talkerProvider);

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

  return dio;
}
