import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'client_error_sink.g.dart';

/// Where every hook reports.
///
/// Silent by default and overridden in `main()` with the diagnostics
/// feature's reporter — the same shape as `maintenanceReporterProvider`, so
/// nothing in `core` imports a feature. Kept alive because the hooks capture
/// it once at install time.
@Riverpod(keepAlive: true)
ClientErrorSink clientErrorSink(Ref ref) => const SilentClientErrorSink();
