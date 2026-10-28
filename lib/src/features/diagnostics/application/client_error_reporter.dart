import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/page_beacon.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/diagnostics/page_beacon_web.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/current_route.dart';
import 'package:playchess2earn/src/features/diagnostics/application/providers.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'client_error_reporter.g.dart';

/// The sink behind every hook: decides what is worth a row, stamps it with
/// where the user was, and ships it in batches that cannot become a storm.
///
/// Wired to `clientErrorSinkProvider` in `main()`, the way the maintenance
/// notifier is wired to `maintenanceReporterProvider`. Two rules keep the
/// backend safe from its own diagnostics: a defect is reported once per
/// window whatever it does in between, and nothing here retries more than
/// once. The rest is timing — an error the user is about to reload away from
/// goes out at once, the others wait two seconds for company.
@Riverpod(keepAlive: true)
class ClientErrorReporter extends _$ClientErrorReporter
    implements ClientErrorSink {
  /// One row per defect per window: a provider failure cascading into its
  /// dependents, or riverpod's ten retries of one endpoint, share a
  /// fingerprint and land once.
  static const Duration dedupeWindow = Duration(minutes: 5);

  /// Distinct defects per [dedupeWindow] before the rest are dropped — a
  /// build error repainting every frame must not become a thousand rows.
  static const int maxPerWindow = 20;

  /// How long an ordinary report waits for company before a flush.
  static const Duration debounce = Duration(seconds: 2);

  /// A queue this long flushes without waiting.
  static const int flushAt = 10;

  /// What the server accepts in one batch; a longer queue goes in several.
  static const int batchSize = 20;

  /// Reports kept while the backend is not answering.
  static const int maxQueued = 50;

  /// The wait after a failed send before its one retry, and after the retry
  /// fails before anything else is tried.
  static const Duration retryPause = Duration(seconds: 60);

  final String _buildId = const String.fromEnvironment(
    'BUILD_ID',
    defaultValue: 'dev',
  );

  final String _platform = kIsWeb ? 'web' : defaultTargetPlatform.name;

  /// Fingerprint → when it was last accepted, pruned to the window.
  final Map<String, DateTime> _acceptedAt = {};

  /// Only ever appended to and trimmed from the front, so the first
  /// [batchSize] entries are always the batch in flight.
  final List<ClientErrorReport> _queue = [];

  Timer? _debounce;
  Timer? _pause;
  bool _isFlushing = false;

  /// Whether the batch at the head of the queue has failed once already.
  bool _isRetrying = false;

  /// Whether the cap has been announced for the current run of drops.
  bool _isCapped = false;

  @override
  void build() {
    // The browser's own last word before the page is discarded. A no-op off
    // the web, where a reload cannot cut a request in half.
    final removeListener = whenPageHidden(flushBeforeUnload);

    ref.onDispose(() {
      removeListener();
      _debounce?.cancel();
      _pause?.cancel();
    });
  }

  /// Total: this runs inside `FlutterError.onError`, `Logger.log` and
  /// `providerDidFail`, and an exception here would land in the very handler
  /// that called it.
  @override
  void report(ClientErrorReport report) {
    try {
      _accept(report);
    } catch (error, stack) {
      if (kDebugMode) debugPrint('ClientErrorReporter failed: $error\n$stack');
    }
  }

  /// Hands whatever is queued to the browser, on the way out.
  ///
  /// An ordinary report waits two seconds for company, and a user whose page
  /// has broken reloads inside those two seconds — taking the XHR with it. A
  /// beacon is delivered after the page is gone, so this is the only send that
  /// survives the reload the report is about.
  ///
  /// Total, like [report]: it runs inside a browser event, where a throw has
  /// nowhere to go. Reports the browser would not take stay queued, so the
  /// ordinary flush still owns them.
  void flushBeforeUnload() {
    try {
      while (_queue.isNotEmpty) {
        final batch = _queue.take(batchSize).toList();

        final isQueued = ref
            .read(sendClientErrorsByBeaconUseCaseProvider)
            .call(
              ClientErrorBatch(
                reports: batch,
                buildId: _buildId,
                platform: _platform,
              ),
            );

        if (!isQueued) return;

        _queue.removeRange(0, batch.length);
      }
    } catch (error, stack) {
      if (kDebugMode) debugPrint('ClientErrorReporter failed: $error\n$stack');
    }
  }

  void _accept(ClientErrorReport report) {
    // A wall is already up saying the platform is gone; every request and
    // socket failing behind it is that one fact, not a defect each.
    if (_isOutageNoise(report)) return;

    final now = DateTime.now();

    _acceptedAt.removeWhere(
      (_, acceptedAt) => now.difference(acceptedAt) >= dedupeWindow,
    );

    if (_acceptedAt.containsKey(report.fingerprint)) return;

    if (_acceptedAt.length >= maxPerWindow) {
      if (!_isCapped) {
        _isCapped = true;

        if (kDebugMode) {
          debugPrint(
            'ClientErrorReporter: $maxPerWindow defects in '
            '${dedupeWindow.inMinutes} min, dropping the rest',
          );
        }
      }

      return;
    }

    _isCapped = false;
    _acceptedAt[report.fingerprint] = now;

    if (kDebugMode) {
      debugPrint(
        'ClientErrorReporter: ${report.kind.name} '
        '${report.source ?? ''} ${report.message.split('\n').first}',
      );
    }

    // Counted as accepted so it does not come back under another timing,
    // but there is no room to keep it.
    if (_queue.length >= maxQueued) return;

    _queue.add(report.copyWith(route: ref.read(currentRouteProvider)));

    // The page is about to be reloaded or closed; two seconds is too long.
    _scheduleFlush(
      isUrgent: switch (report.kind) {
        .uncaught || .flutter => true,
        .provider || .network || .realtime || .log => false,
      },
    );
  }

  bool _isOutageNoise(ClientErrorReport report) => switch (report.kind) {
    .network || .realtime => ref.read(maintenanceSignalProvider).isDown,
    .uncaught || .flutter || .provider || .log => false,
  };

  void _scheduleFlush({required bool isUrgent}) {
    // Paused after a failure: the retry timer is the next flush.
    if (_pause != null) return;

    if (isUrgent || _queue.length >= flushAt) {
      _debounce?.cancel();
      _debounce = null;
      unawaited(_flush());

      return;
    }

    _debounce ??= Timer(debounce, () {
      _debounce = null;
      unawaited(_flush());
    });
  }

  /// Sends the queue a batch at a time. A flush that is already running
  /// picks up whatever was queued behind it, so there is never more than one
  /// request in flight.
  Future<void> _flush() async {
    if (_isFlushing || _pause != null || _queue.isEmpty) return;

    _isFlushing = true;

    try {
      while (_queue.isNotEmpty) {
        final batch = _queue.take(batchSize).toList();

        try {
          await ref
              .read(sendClientErrorsUseCaseProvider)
              .call(
                ClientErrorBatch(
                  reports: batch,
                  buildId: _buildId,
                  platform: _platform,
                ),
              );
        } catch (_) {
          if (ref.mounted) _onSendFailed(batch);

          return;
        }

        if (!ref.mounted) return;

        _isRetrying = false;
        _queue.removeRange(0, batch.length);
      }
    } finally {
      _isFlushing = false;
    }
  }

  /// The batch is kept for one retry after the pause; a second failure drops
  /// it, so reports made during an outage land when the backend returns
  /// without the client ever hammering it.
  void _onSendFailed(List<ClientErrorReport> batch) {
    if (_isRetrying) {
      _queue.removeRange(0, batch.length);
    }

    _isRetrying = !_isRetrying;

    _pause = Timer(retryPause, () {
      _pause = null;
      unawaited(_flush());
    });
  }
}
