import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';

/// Runs [body] in a zone that reports what nobody caught.
///
/// On the web the engine never invokes `PlatformDispatcher.onError`, so an
/// error escaping a Future, a timer or a socket callback only ever reaches a
/// zone handler — this is the one around `main()`. `runApp` has to share the
/// zone with `WidgetsFlutterBinding.ensureInitialized()`, which is why the
/// whole of `main()` goes in [body], not just the app.
///
/// [sink] is asked per error rather than captured: the container that owns
/// the real sink is created inside [body], some way in. Until then an error
/// is printed, which is what it did before there was a guard.
void runGuardedForClientErrors(
  FutureOr<void> Function() body, {
  required ClientErrorSink? Function() sink,
}) {
  runZonedGuarded(body, (error, stack) {
    final target = sink();

    // Before the container exists — and in a debug build regardless, where a
    // one-line report is no substitute for the trace — say it on the console,
    // as the default handler would have.
    if (target == null || kDebugMode) debugPrint('Uncaught: $error\n$stack');

    // The same verdict every other hook gives: a request cancelled by a
    // provider going away is ours, not a defect — and it does escape into the
    // zone when the provider is gone before the answer.
    if (isExpectedClientError(error)) return;

    target?.report(ClientErrorReport.fromError(.uncaught, error, stack));
  });
}
