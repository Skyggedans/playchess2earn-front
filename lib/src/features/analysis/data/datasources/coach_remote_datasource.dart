import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/analysis/data/models/coach_model.dart';
import 'package:playchess2earn/src/features/analysis/data/sse/server_sent_events.dart';

/// The coach's answer refused before it started — or a request that never got
/// an answer at all, with no [statusCode].
class CoachRequestFailure implements Exception {
  const CoachRequestFailure({this.statusCode, this.body, this.cause});

  final int? statusCode;
  final CoachErrorBodyModel? body;
  final Object? cause;

  @override
  String toString() =>
      'CoachRequestFailure($statusCode, ${body?.error}, ${body?.message})';
}

/// `POST /game/{gameId}/coach`, read as the event stream it answers with.
///
/// Hand-written rather than a retrofit method: retrofit has no way to return
/// a body as it arrives, and the client must be one whose web adapter streams
/// (`streamingDio`).
class CoachRemoteDataSource {
  CoachRemoteDataSource(this._dio, {required this._baseUrl, this._cancelToken});

  /// Between two chunks of an answer, not for the whole of it — the IO
  /// adapter's receive timeout is per read. The model can think for a while
  /// before its first word.
  static const _receiveTimeout = Duration(seconds: 90);

  final Dio _dio;
  final String _baseUrl;
  final CancelToken? _cancelToken;

  Stream<ServerSentEvent> ask(String gameId, CoachRequestModel request) async* {
    final Response<Object?> response;

    try {
      response = await _dio.post<Object?>(
        '$_baseUrl/game/${Uri.encodeComponent(gameId)}/coach',
        data: request.toJson(),
        cancelToken: _cancelToken,
        options: Options(
          responseType: .stream,
          receiveTimeout: _receiveTimeout,
          headers: {
            HttpHeaders.acceptHeader: 'text/event-stream, application/json',
            HttpHeaders.contentTypeHeader: Headers.jsonContentType,
          },
        ),
      );
    } on DioException catch (error) {
      throw CoachRequestFailure(
        statusCode: error.response?.statusCode,
        body: await _errorBodyOf(error.response?.data),
        cause: error,
      );
    }

    yield* _textOf(response.data).transform(const ServerSentEventDecoder());
  }

  /// The body as text. A stream, normally; a whole string when the token
  /// interceptor replayed the request after a refresh on its own client,
  /// which reads the answer in one piece.
  Stream<String> _textOf(Object? data) => switch (data) {
    final ResponseBody body => utf8.decoder.bind(body.stream),
    final String text => Stream.value(text),
    final List<int> bytes => Stream.value(utf8.decode(bytes)),
    _ => const Stream.empty(),
  };

  Future<CoachErrorBodyModel?> _errorBodyOf(Object? data) async {
    try {
      final text = switch (data) {
        final ResponseBody body => await utf8.decoder.bind(body.stream).join(),
        final String text => text,
        _ => null,
      };

      final json = switch (data) {
        final Map<String, dynamic> map => map,
        _ when text != null && text.isNotEmpty => jsonDecode(text),
        _ => null,
      };

      return json is Map<String, dynamic>
          ? CoachErrorBodyModel.fromJson(json)
          : null;
    } on Object {
      return null;
    }
  }
}
