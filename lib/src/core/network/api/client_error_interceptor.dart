import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';

/// Reports every request that failed on the platform's side, never one the
/// platform answered.
///
/// Registered inside `createDio` like `MaintenanceInterceptor`, so it sees
/// both the plain and the authorized client — and registered LAST, after the
/// caller's interceptors: `TokenInterceptor` replays a 401 through its own
/// bare Dio and hands a failed replay on with `handler.next`, which only the
/// interceptors after it ever see. Before it, a 5xx on the replay is lost.
///
/// A 4xx, a cancelled request and a declared outage are decisions, not
/// defects (`isExpectedClientError` draws the line); everything else — a
/// 5xx, a timeout, no connection — is a row. The error itself always goes
/// on to the caller untouched.
class ClientErrorInterceptor extends Interceptor {
  ClientErrorInterceptor(this._sink);

  final ClientErrorSink _sink;

  /// Exempt from its own accounting: the reporter sends through a bare Dio,
  /// so this never fires in the app, but a reporter that could feed itself is
  /// the one way to turn an outage into a storm.
  static const _ownPath = '/client-errors';

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (!_isOwnReport(err.requestOptions) && !isExpectedClientError(err)) {
      _sink.report(ClientErrorReport.fromDio(err));
    }

    handler.next(err);
  }

  bool _isOwnReport(RequestOptions options) => options.path.contains(_ownPath);
}
