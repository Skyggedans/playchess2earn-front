import 'package:dio/dio.dart';

/// A web page where the API should have answered (EG-369).
///
/// Carried as the [DioException.error] of the failure the guard raises, so
/// everything downstream can recognise this one shape without matching on a
/// message: [isHtmlResponseError] is the only reader, and the retry rule and
/// the outage watch both ask it.
class HtmlResponse implements Exception {
  const HtmlResponse({required this.contentType});

  /// What the page said it was, kept for the report.
  final String contentType;

  @override
  String toString() => 'HtmlResponse($contentType)';
}

/// Whether [error] is a request for JSON that came back as a page.
///
/// Shared, like `isDeclaredMaintenanceError`, so the callers that branch on it
/// cannot drift apart.
bool isHtmlResponseError(DioException error) => error.error is HtmlResponse;

/// Fails a request for JSON that is answered with HTML, instead of handing the
/// page on to be parsed as a model.
///
/// The defect this exists for is not a build mistake but what the client did
/// with one (EG-369). A web build with an empty `baseUrl` sends every call to
/// the page's own origin; a static SPA server falls back to `index.html` for
/// unknown paths, so `/lobby`, `/user/@me` and `/geo/status` all came back
/// **200 with an HTML body**. Nothing failed, so nothing was reported: the
/// lobby sat on its spinner forever, offered no retry, and said nothing.
///
/// The same shape appears wherever an HTML-serving layer sits in front of the
/// API path — an SPA fallback, a misconfigured reverse proxy, a captive
/// portal, a deploy where the API host moved — and in all of them a 200 that
/// carries a page means our API is not what answered. So the guard is about
/// the answer, not the build: it turns every one of those into an ordinary,
/// stated, retryable failure.
///
/// Only requests that asked for JSON are guarded. The PGN, recording and
/// spreadsheet endpoints ask for text on purpose
/// (`@DioResponseType(ResponseType.plain)`) and are left with whatever they
/// get; this is about getting something other than what the caller asked for,
/// not about HTML as such.
///
/// Registered inside `createDio` ahead of `MaintenanceInterceptor`, and the
/// rejection is passed to the interceptors after it, so both the outage watch
/// and the client-error reporter see it as the failure it is.
class ContentTypeInterceptor extends Interceptor {
  /// The two types a page arrives as. Matched on the prefix, so a charset
  /// (`text/html; charset=utf-8`) is the same type, not a different one.
  static const _pageTypes = ['text/html', 'application/xhtml+xml'];

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    final contentType = response.headers.value(Headers.contentTypeHeader);

    if (contentType == null ||
        options.responseType != .json ||
        !_isPage(contentType)) {
      handler.next(response);

      return;
    }

    handler.reject(
      DioException(
        requestOptions: options,
        response: response,
        type: .badResponse,
        error: HtmlResponse(contentType: contentType),
        message:
            '${options.method} ${options.uri} answered with $contentType '
            'instead of JSON — something other than the API is serving this '
            'path.',
      ),
      // The interceptors registered after this one must hear about it: the
      // outage watch counts it against reachability, and the client-error
      // reporter is how a deploy serving pages where the API should be ever
      // gets found. A plain `reject` would skip both.
      true,
    );
  }

  bool _isPage(String contentType) {
    final type = contentType.toLowerCase();

    return _pageTypes.any(type.startsWith);
  }
}
