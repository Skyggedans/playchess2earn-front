import 'dart:io';

import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';

/// A 503 the server itself produced to say the whole platform is down for work.
///
/// Deliberately narrower than "any 503": `APPEAL_NO_REVIEWERS` is also a 503 and
/// means "try again in a minute". Anything that branches on an outage must ask
/// THIS, never the status alone — shared so the two callers cannot drift.
bool isDeclaredMaintenanceError(DioException error) =>
    error.response?.statusCode == HttpStatus.serviceUnavailable &&
    apiErrorCodeOf(error) == maintenanceErrorCode;

/// The code the server stamps on a maintenance refusal.
const String maintenanceErrorCode = 'MAINTENANCE';

/// Where [MaintenanceInterceptor] reports what it saw.
///
/// A neutral contract in `core` so the network layer never imports the
/// maintenance feature — the same split `SessionGateway` makes for auth, wired
/// together once in `main()`. Unwired, it is silent, which is what a widget test
/// that has no opinion about outages wants.
abstract interface class MaintenanceReporter {
  /// The server said, in as many words, that it is down for work.
  void reportDeclared();

  /// A request got no usable answer at all.
  void reportFailure();

  /// A request came back. Whatever else is wrong, the platform is reachable.
  void reportSuccess();
}

/// Watches every response for the two things that mean "the platform is down".
///
/// Registered inside `createDio`, so it sees traffic from both the plain and the
/// authorized client without either of them opting in.
///
/// **A bare 503 is not enough to act on.** `APPEAL_NO_REVIEWERS` is also a 503
/// and means "try again in a minute", not "the platform is down" — walling the
/// app off on any 503 would break appeals. So a declared outage is a 503 that
/// also carries [maintenanceErrorCode], and every other 503 passes through here
/// untouched.
class MaintenanceInterceptor extends Interceptor {
  MaintenanceInterceptor(this._reporter);

  final MaintenanceReporter _reporter;

  /// Exempt from its own accounting: the probe that checks whether the platform
  /// is down must not feed the counter that decides whether the platform is down.
  static const _statusPath = '/maintenance/status';

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (!_isOwnProbe(response.requestOptions)) {
      _reporter.reportSuccess();
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (_isOwnProbe(err.requestOptions)) {
      handler.next(err);

      return;
    }

    if (isDeclaredMaintenanceError(err)) {
      _reporter.reportDeclared();
      handler.next(err);

      return;
    }

    if (_isReachabilityFailure(err)) {
      _reporter.reportFailure();
    }

    handler.next(err);
  }

  bool _isOwnProbe(RequestOptions options) =>
      options.path.contains(_statusPath);

  /// A request that produced no answer from the application.
  ///
  /// A 503 that carries any error code at all was produced BY the application,
  /// so the platform is plainly reachable and this must not count it. A 503 with
  /// no code is a proxy or a dead upstream, and does.
  ///
  /// So does a page where JSON should be (EG-369): whatever its status says,
  /// an SPA fallback or a proxy answered and our API did not, which is as
  /// absent as a timeout.
  bool _isReachabilityFailure(DioException err) {
    if (isHtmlResponseError(err)) return true;

    final status = err.response?.statusCode;

    if (status == null) {
      return const {
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.sendTimeout,
      }.contains(err.type);
    }

    if (status == HttpStatus.serviceUnavailable) {
      return apiErrorCodeOf(err) == null;
    }

    return status == HttpStatus.badGateway ||
        status == HttpStatus.gatewayTimeout;
  }
}
