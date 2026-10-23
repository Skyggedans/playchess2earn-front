import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/bootstrap.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';

/// The static SPA server of EG-369: every unknown path falls back to the
/// bundle's own `index.html`, served as a cheerful 200.
class _SpaFallback implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '<!DOCTYPE html><html><head><title>PlayChess2Earn</title></head>'
    '<body><div id="app"></div></body></html>',
    200,
    headers: {
      Headers.contentTypeHeader: ['text/html; charset=utf-8'],
    },
  );

  @override
  void close({bool force = false}) {}
}

/// Reads the lobby off a server that answers with a page, and hands back the
/// failure. Fails the test if the read somehow succeeds.
Future<DioException> _readLobby({required bool guarded}) async {
  const baseUrl = 'http://test.local';

  final dio = Dio(BaseOptions(baseUrl: baseUrl))
    ..httpClientAdapter = _SpaFallback();

  if (guarded) {
    dio.interceptors.add(ContentTypeInterceptor());
  }

  try {
    await LobbyApi(dio, baseUrl: baseUrl).getGames();
  } on DioException catch (error) {
    return error;
  }

  fail('the page was accepted as a lobby');
}

void main() {
  /// EG-369 at the level it was found: `GET /lobby` came back 200 with the
  /// SPA's own `index.html`, the lobby sat on its spinner, offered no retry
  /// and said nothing.
  test(
    'a page where the lobby should be fails the read, and says so',
    () async {
      final error = await _readLobby(guarded: true);

      expect(isHtmlResponseError(error), isTrue);
      expect(error.message, contains('text/html'));
      expect(error.response?.statusCode, 200);
    },
  );

  /// Why the spinner never turned into an error: left to itself, the failure
  /// to parse the page as a model arrives from dio/retrofit as a
  /// `DioException [unknown]` carrying neither a response nor a message —
  /// nothing to show anyone — and the retry rule, seeing no status to judge,
  /// spends its whole exponential budget on a server that will answer with
  /// the very same page every time.
  test('left unguarded, the same read fails with nothing to show', () async {
    final error = await _readLobby(guarded: false);

    expect(error.response, isNull);
    expect(error.message, isNull);
    expect(appRetry(0, error), isNotNull);
  });

  test('guarded, it is not retried either', () async {
    expect(appRetry(0, await _readLobby(guarded: true)), isNull);
  });
}
