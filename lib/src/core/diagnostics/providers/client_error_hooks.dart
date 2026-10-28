import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'client_error_hooks.g.dart';

/// Installs the three process-wide hooks that feed [clientErrorSinkProvider]
/// and takes them out again when the container goes.
///
/// Read once at boot, before Firebase and before `runApp`. Every hook chains
/// to whatever handler it found, so Talker's debug printing is unchanged, and
/// on dispose each one is restored only if it is still ours — a handler
/// somebody installed on top is theirs to keep.
///
/// The zone guard around `main()` is the fourth hook and lives there: on the
/// web the engine never invokes `PlatformDispatcher.onError`, so uncaught
/// async errors only reach us through the zone.
@Riverpod(keepAlive: true)
void clientErrorHooks(Ref ref) {
  // Talker replaces `FlutterError.onError` outright. Watching it first
  // guarantees its handler is the one we chain to, keeps the autoDispose
  // talker alive, and puts our install after its on a rebuild.
  ref.watch(talkerProvider);

  final sink = ref.watch(clientErrorSinkProvider);
  final previousOnError = FlutterError.onError;
  final previousPlatformOnError = PlatformDispatcher.instance.onError;

  void onFlutterError(FlutterErrorDetails details) {
    // The framework itself ignores silent errors in release: a failed image
    // load is the environment, not the app.
    if (!details.silent) {
      sink.report(
        ClientErrorReport.fromError(
          .flutter,
          details.exception,
          details.stack,
          source: details.library,
        ),
      );
    }

    previousOnError?.call(details);
  }

  // Native builds only; the web engine stores this callback and never calls
  // it. Handled (`true`) so the engine does not also print it, and so the
  // zone guard, which sees the same error next, is the only other reporter.
  bool onPlatformError(Object error, StackTrace stack) {
    sink.report(ClientErrorReport.fromError(.uncaught, error, stack));
    previousPlatformOnError?.call(error, stack);

    return true;
  }

  FlutterError.onError = onFlutterError;
  PlatformDispatcher.instance.onError = onPlatformError;

  // The failures the app already catches and logs — push registration, chat
  // history, a notifications page — with the record's own words first. An
  // expected error is still worth the log line, not a row.
  final subscription = Logger.root.onRecord.listen((record) {
    final error = record.error;

    if (record.level < Level.WARNING || error == null) return;

    if (isExpectedClientError(error)) return;

    if (isLibraryHousekeepingLog(
      loggerName: record.loggerName,
      isSevere: record.level >= Level.SEVERE,
    )) {
      return;
    }

    sink.report(
      ClientErrorReport.fromError(
        .log,
        error,
        record.stackTrace,
        source: record.loggerName,
        message: record.message,
      ),
    );
  });

  ref.onDispose(() {
    subscription.cancel();

    if (identical(FlutterError.onError, onFlutterError)) {
      FlutterError.onError = previousOnError;
    }

    if (identical(PlatformDispatcher.instance.onError, onPlatformError)) {
      PlatformDispatcher.instance.onError = previousPlatformOnError;
    }
  });
}
