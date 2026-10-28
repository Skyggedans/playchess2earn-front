import 'dart:io';

import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/diagnostics/data/api/client_errors_api.dart';
import 'package:playchess2earn/src/features/diagnostics/data/mappers/client_error_mapper.dart';
import 'package:playchess2earn/src/features/diagnostics/data/repositories/client_error_repository_impl.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/repositories/client_error_repository.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/usecases/send_client_errors_by_beacon_use_case.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/usecases/send_client_errors_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

// keepAlive, like the reporter that owns them: nothing listens to these, the
// reporter only ever `ref.read`s them from a flush, and an autoDispose
// provider would be torn down after each read and rebuilt on the next — a
// fresh Dio per flush, and on native a fresh HttpClient nobody closes.
@Riverpod(keepAlive: true)
ClientErrorRepository clientErrorRepository(Ref ref) {
  // Captured once: a flush runs long after build, and a callback is no place
  // to reach for a ref.
  final session = ref.read(sessionGatewayProvider);

  return ClientErrorRepositoryImpl(
    ClientErrorsApi(_bareDio(), baseUrl: AppConfig.baseurl),
    const ClientErrorMapper(),
    readAccessToken: () => session.accessToken,
    beaconUrl: '${AppConfig.baseurl}/client-errors',
  );
}

@Riverpod(keepAlive: true)
SendClientErrorsUseCase sendClientErrorsUseCase(Ref ref) =>
    SendClientErrorsUseCase(
      clientErrorRepository: ref.read(clientErrorRepositoryProvider),
    );

@Riverpod(keepAlive: true)
SendClientErrorsByBeaconUseCase sendClientErrorsByBeaconUseCase(Ref ref) =>
    SendClientErrorsByBeaconUseCase(
      clientErrorRepository: ref.read(clientErrorRepositoryProvider),
    );

/// A backend that accepts the connection and never answers would otherwise
/// pin a flush forever, and the queue behind it.
const Duration _sendTimeout = Duration(seconds: 10);

/// Not `createDio`, on purpose. Every interceptor there is a way for a failed
/// report to feed back into the thing that made it: `MaintenanceInterceptor`
/// would count the failure towards raising the wall, `TokenInterceptor` would
/// turn a stale token into a refresh and a `clearSession`, and
/// `ClientErrorInterceptor` would report the report. This client has none of
/// them, so a failed POST is exactly one failed POST.
Dio _bareDio() => Dio(
  BaseOptions(
    headers: {
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.contentTypeHeader: 'application/json',
    },
    connectTimeout: _sendTimeout,
    sendTimeout: _sendTimeout,
    receiveTimeout: _sendTimeout,
  ),
);
