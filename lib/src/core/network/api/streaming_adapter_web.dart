import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:web/web.dart' as web;

HttpClientAdapter? createStreamingAdapter() => FetchStreamAdapter();

/// A Dio adapter over `fetch`, for the one thing the XHR adapter cannot do:
/// hand a body over chunk by chunk as it arrives.
///
/// Only the parts the streamed requests use: headers, a byte body, a cancel
/// token (an `AbortController`), and the response's status and content type.
/// Dio's own timeouts are not enforced here — a streamed answer has no single
/// deadline, and the cancel token is how a caller stops waiting.
class FetchStreamAdapter implements HttpClientAdapter {
  final Set<web.AbortController> _inFlight = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final abort = web.AbortController();

    _inFlight.add(abort);
    unawaited(cancelFuture?.then((_) => abort.abort()));

    final body = requestStream == null
        ? null
        : await requestStream.fold(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );

    final headers = web.Headers();

    options.headers.forEach((name, value) {
      if (value != null) headers.append(name, '$value');
    });

    final web.Response response;

    try {
      response = await web.window
          .fetch(
            options.uri.toString().toJS,
            web.RequestInit(
              method: options.method,
              headers: headers,
              body: body?.takeBytes().toJS,
              signal: abort.signal,
              credentials: options.extra['withCredentials'] == true
                  ? 'include'
                  : 'same-origin',
            ),
          )
          .toDart;
    } on Object catch (error, stackTrace) {
      _inFlight.remove(abort);

      throw DioException(
        requestOptions: options,
        error: error,
        stackTrace: stackTrace,
        type: abort.signal.aborted ? .cancel : .connectionError,
      );
    }

    final contentType = response.headers.get('content-type');

    return ResponseBody(
      _read(response, abort),
      response.status,
      statusMessage: response.statusText,
      headers: {
        if (contentType != null) Headers.contentTypeHeader: [contentType],
      },
    );
  }

  Stream<Uint8List> _read(
    web.Response response,
    web.AbortController abort,
  ) async* {
    final stream = response.body;

    if (stream == null) {
      _inFlight.remove(abort);

      return;
    }

    final reader = stream.getReader() as web.ReadableStreamDefaultReader;

    try {
      // A read per chunk, each awaited before the next: the reader is a
      // cursor and nothing iterable stands in for it.
      while (true) {
        final result = await reader.read().toDart;

        if (result.done) break;

        final value = result.value;

        if (value != null) yield (value as JSUint8Array).toDart;
      }
    } finally {
      _inFlight.remove(abort);
      // A listener that stopped early leaves the connection open otherwise.
      abort.abort();
    }
  }

  @override
  void close({bool force = false}) {
    for (final abort in _inFlight) {
      abort.abort();
    }

    _inFlight.clear();
  }
}
