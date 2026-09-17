// The diagnostics feature's cross-feature surface.
//
// `main()` wires the reporter to `clientErrorSinkProvider`; nothing else
// should need to know reports exist, because every hook that makes one lives
// in `core`.
export 'package:playchess2earn/src/features/diagnostics/application/client_error_reporter.dart'
    show clientErrorReporterProvider;
