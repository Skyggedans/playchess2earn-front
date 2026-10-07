import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/auth/application/session_providers.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

/// Answers every request with [_statusCode], and remembers each one.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this._statusCode);

  final int _statusCode;

  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString('', _statusCode);
  }

  @override
  void close({bool force = false}) {}
}

/// Never answers: only a cancel ends the request.
class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await (cancelFuture ?? Completer<void>().future);

    throw DioException.requestCancelled(
      requestOptions: options,
      reason: 'cancelled',
    );
  }

  @override
  void close({bool force = false}) {}
}

class _InMemoryTokenRepository implements TokenRepository {
  _InMemoryTokenRepository({this._access, this._refresh});

  String? _access;
  String? _refresh;

  @override
  Future<String?> get accessToken async => _access;

  @override
  Future<String?> get refreshToken async => _refresh;

  @override
  Future<void> setAccessToken(String token) async {
    _access = token;
  }

  @override
  Future<void> setRefreshToken(String token) async {
    _refresh = token;
  }

  @override
  Future<void> clearAccessToken() async {
    _access = null;
  }

  @override
  Future<void> clearRefreshToken() async {
    _refresh = null;
  }

  @override
  Future<void> clearAllTokens() async {
    _access = null;
    _refresh = null;
  }
}

class _RecordingSink implements ClientErrorSink {
  final reports = <ClientErrorReport>[];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// The app's plain client, as `dioProvider` builds it, answering through
/// [adapter]; kept alive so the sign-out finds this very client.
ProviderContainer _container(
  HttpClientAdapter adapter, {
  required TokenRepository tokens,
  ClientErrorSink? sink,
}) {
  final container = ProviderContainer(
    overrides: [
      tokenRepositoryProvider.overrideWithValue(tokens),
      if (sink != null) clientErrorSinkProvider.overrideWithValue(sink),
    ],
  );

  addTearDown(container.dispose);
  container.listen(dioProvider, (_, _) {});
  container.read(dioProvider).httpClientAdapter = adapter;

  return container;
}

String _line(RequestOptions request) => '${request.method} ${request.uri.path}';

void main() {
  // EG-538. The sign-out goes through the plain client, where /auth/login and
  // /auth/token live: the authorized one answers a 401 with a refresh and a
  // second sign-out, which a sign-out has no use for.
  test(
    'sign-out reaches POST /auth/logout on the plain client, carrying both tokens',
    () async {
      final adapter = _RecordingAdapter(204);

      final container = _container(
        adapter,
        tokens: _InMemoryTokenRepository(access: 'acc', refresh: 'ref'),
      );

      await container.read(signOutUseCaseProvider).call();

      expect(adapter.requests.map(_line), ['POST /auth/logout']);
      expect(adapter.requests.single.data, {
        'accessToken': 'acc',
        'refreshToken': 'ref',
      });
      expect(
        adapter.requests.single.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')),
      );
    },
  );

  test(
    'a 401 on sign-out is not refreshed, and the tokens are gone anyway',
    () async {
      final adapter = _RecordingAdapter(401);
      final tokens = _InMemoryTokenRepository(access: 'acc', refresh: 'ref');
      final container = _container(adapter, tokens: tokens);

      await expectLater(
        container.read(signOutUseCaseProvider).call(),
        completes,
      );

      expect(adapter.requests.map(_line), ['POST /auth/logout']);
      expect(await tokens.accessToken, isNull);
      expect(await tokens.refreshToken, isNull);
    },
  );

  test(
    'a sign-out the server never answers gives up after its timeout, and is no client error',
    () async {
      final sink = _RecordingSink();

      final container = _container(
        _SilentAdapter(),
        tokens: _InMemoryTokenRepository(),
        sink: sink,
      );

      final source = AuthRemoteDataSource(
        AuthApi(container.read(dioProvider)),
        signOutTimeout: const Duration(milliseconds: 50),
      );

      await expectLater(
        source
            .signOut(accessToken: 'acc', refreshToken: 'ref')
            .timeout(const Duration(seconds: 5)),
        throwsA(isNot(isA<TimeoutException>())),
      );

      expect(sink.reports, isEmpty);
    },
  );
}
