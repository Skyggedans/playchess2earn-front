import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';

/// Where the hooks hand what they caught.
///
/// A neutral contract in `core` so the hooks, the Dio interceptor and the
/// provider observer never import the diagnostics feature — the same split
/// `MaintenanceReporter` makes for outages, wired together once in `main()`.
/// Unwired, it is [SilentClientErrorSink], which is what a widget test that
/// has no opinion about error reporting wants.
///
/// [report] runs synchronously inside `FlutterError.onError`, `Logger.log`
/// and `providerDidFail`, so an implementation must never throw and must
/// return quickly; anything slow is queued behind it.
abstract interface class ClientErrorSink {
  void report(ClientErrorReport report);
}

/// The sink that does nothing — the default until `main()` wires the real one.
class SilentClientErrorSink implements ClientErrorSink {
  const SilentClientErrorSink();

  @override
  void report(ClientErrorReport report) {}
}
