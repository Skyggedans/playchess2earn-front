import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/fingerprint.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/current_route.dart';
import 'package:playchess2earn/src/features/diagnostics/application/client_error_reporter.dart';
import 'package:playchess2earn/src/features/diagnostics/application/providers.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/repositories/client_error_repository.dart';
import 'package:playchess2earn/src/features/maintenance/application/maintenance_provider.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';

/// Records every batch; fails each send while [isFailing].
class _FakeRepository implements ClientErrorRepository {
  final List<ClientErrorBatch> batches = [];

  /// The batches handed to the browser on the way out.
  final List<ClientErrorBatch> beacons = [];

  bool isFailing = false;

  /// What the browser answers — false off the web, and when the page has
  /// already spent its beacon budget.
  bool isBeaconRefused = false;

  @override
  Future<void> send(ClientErrorBatch batch) async {
    batches.add(batch);

    if (isFailing) throw Exception('502');
  }

  @override
  bool sendByBeacon(ClientErrorBatch batch) {
    beacons.add(batch);

    return !isBeaconRefused;
  }
}

/// Pins the signal, so the reporter is tested without the notifier's
/// networking.
class _FixedSignal extends MaintenanceSignalNotifier {
  _FixedSignal(this._signal);

  final MaintenanceSignal _signal;

  @override
  MaintenanceSignal build() => _signal;
}

ClientErrorReport _report(
  String message, {
  ClientErrorKind kind = .provider,
  String? source,
}) => ClientErrorReport(
  kind: kind,
  message: message,
  source: source,
  occurredAt: DateTime(2026, 9, 17, 12),
  fingerprint: clientErrorFingerprint(
    kind: kind,
    message: message,
    source: source,
  ),
);

/// `defect a`, `defect b`, … — a digit would be normalised away by the
/// fingerprint and every one would be the same defect.
String _defect(int i) => 'defect ${String.fromCharCode(0x61 + i)}';

/// The reporter with a fake repository, plus the container to dispose at the
/// end of the test body — its timers are fake ones, and `testWidgets` checks
/// for pending timers before any tear-down runs.
({
  ProviderContainer container,
  ClientErrorReporter reporter,
  _FakeRepository repository,
})
_harness({MaintenanceSignal signal = const MaintenanceSignal()}) {
  final repository = _FakeRepository();

  final container = ProviderContainer(
    overrides: [
      clientErrorRepositoryProvider.overrideWithValue(repository),
      maintenanceSignalProvider.overrideWith(() => _FixedSignal(signal)),
    ],
  );

  return (
    container: container,
    reporter: container.read(clientErrorReporterProvider.notifier),
    repository: repository,
  );
}

void main() {
  group('accepting', () {
    testWidgets('a defect is reported once per window', (tester) async {
      final h = _harness();

      h.reporter.report(_report('Bad state: boom'));
      h.reporter.report(_report('Bad state: boom'));
      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches, hasLength(1));
      expect(h.repository.batches.single.reports, hasLength(1));

      h.container.dispose();
    });

    testWidgets('a different defect in the same window still lands', (
      tester,
    ) async {
      final h = _harness();

      h.reporter.report(_report('Bad state: boom'));
      h.reporter.report(_report('Bad state: other'));
      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches.single.reports, hasLength(2));

      h.container.dispose();
    });

    testWidgets('the ${ClientErrorReporter.maxPerWindow + 1}th defect in a '
        'window is dropped', (tester) async {
      final h = _harness();

      for (final i in Iterable<int>.generate(
        ClientErrorReporter.maxPerWindow + 1,
      )) {
        h.reporter.report(_report(_defect(i)));
      }

      await tester.pump(ClientErrorReporter.debounce);

      final sent = h.repository.batches.expand((b) => b.reports).toList();

      expect(sent, hasLength(ClientErrorReporter.maxPerWindow));
      expect(sent.map((r) => r.message), isNot(contains(_defect(20))));

      h.container.dispose();
    });

    testWidgets('network and realtime noise is dropped behind the wall', (
      tester,
    ) async {
      final h = _harness(signal: const MaintenanceSignal(kind: .unreachable));

      h.reporter.report(_report('HTTP 503', kind: .network));
      h.reporter.report(_report('closed', kind: .realtime));
      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches, isEmpty);

      h.container.dispose();
    });

    /// The wall only explains transport; the app breaking behind it is still
    /// the app breaking.
    testWidgets('a defect behind the wall still lands', (tester) async {
      final h = _harness(signal: const MaintenanceSignal(kind: .scheduled));

      h.reporter.report(_report('Bad state: boom', kind: .flutter));
      await tester.pump();

      expect(h.repository.batches, hasLength(1));

      h.container.dispose();
    });
  });

  group('flushing', () {
    testWidgets('a framework error goes out without waiting', (tester) async {
      final h = _harness();

      h.reporter.report(_report('Bad state: boom', kind: .flutter));
      await tester.pump();

      expect(h.repository.batches, hasLength(1));

      h.container.dispose();
    });

    testWidgets('an uncaught error goes out without waiting', (tester) async {
      final h = _harness();

      h.reporter.report(_report('Bad state: boom', kind: .uncaught));
      await tester.pump();

      expect(h.repository.batches, hasLength(1));

      h.container.dispose();
    });

    testWidgets('ordinary reports wait for company, then go as one batch', (
      tester,
    ) async {
      final h = _harness();

      h.reporter.report(_report('one'));
      h.reporter.report(_report('two'));
      h.reporter.report(_report('three'));
      await tester.pump();

      expect(h.repository.batches, isEmpty, reason: 'still debouncing');

      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches, hasLength(1));
      expect(h.repository.batches.single.reports.map((r) => r.message), [
        'one',
        'two',
        'three',
      ]);

      h.container.dispose();
    });

    testWidgets('a queue of ${ClientErrorReporter.flushAt} goes at once', (
      tester,
    ) async {
      final h = _harness();

      for (final i in Iterable<int>.generate(ClientErrorReporter.flushAt)) {
        h.reporter.report(_report(_defect(i)));
      }

      await tester.pump();

      expect(h.repository.batches, hasLength(1));
      expect(
        h.repository.batches.single.reports,
        hasLength(ClientErrorReporter.flushAt),
      );

      h.container.dispose();
    });

    testWidgets('the envelope names the build and the platform, each report '
        'its route', (tester) async {
      final h = _harness();

      h.container.read(currentRouteProvider.notifier).set('/game/:id');
      h.reporter.report(_report('Bad state: boom'));
      await tester.pump(ClientErrorReporter.debounce);

      final batch = h.repository.batches.single;

      expect(batch.buildId, 'dev');
      expect(batch.platform, defaultTargetPlatform.name);
      expect(batch.reports.single.route, '/game/:id');

      h.container.dispose();
    });

    testWidgets('a report made before any navigation has no route', (
      tester,
    ) async {
      final h = _harness();

      h.reporter.report(_report('Bad state: boom'));
      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches.single.reports.single.route, isNull);

      h.container.dispose();
    });
  });

  group('a failed send', () {
    testWidgets('is retried once after the pause, then dropped', (
      tester,
    ) async {
      final h = _harness();

      h.repository.isFailing = true;
      h.reporter.report(_report('Bad state: boom', kind: .flutter));
      await tester.pump();

      expect(h.repository.batches, hasLength(1));

      // Nothing is tried during the pause, whatever arrives.
      h.reporter.report(_report('Bad state: other', kind: .flutter));
      await tester.pump(const Duration(seconds: 30));

      expect(h.repository.batches, hasLength(1));

      await tester.pump(ClientErrorReporter.retryPause);

      expect(h.repository.batches, hasLength(2), reason: 'the one retry');
      expect(
        h.repository.batches.last.reports.map((r) => r.message),
        ['Bad state: boom', 'Bad state: other'],
        reason: 'the batch was kept, with what arrived meanwhile',
      );

      await tester.pump(ClientErrorReporter.retryPause);

      expect(h.repository.batches, hasLength(2), reason: 'no third attempt');

      h.container.dispose();
    });

    testWidgets('does not keep a later, healthy report from landing', (
      tester,
    ) async {
      final h = _harness();

      h.repository.isFailing = true;
      h.reporter.report(_report('Bad state: boom', kind: .flutter));
      await tester.pump();
      await tester.pump(ClientErrorReporter.retryPause);
      await tester.pump(ClientErrorReporter.retryPause);

      expect(h.repository.batches, hasLength(2));

      h.repository.isFailing = false;
      h.reporter.report(_report('Bad state: later', kind: .flutter));
      await tester.pump();

      expect(h.repository.batches, hasLength(3));
      expect(
        h.repository.batches.last.reports.map((r) => r.message),
        ['Bad state: later'],
        reason: 'the dropped batch stays dropped',
      );

      h.container.dispose();
    });

    testWidgets('whose retry succeeds clears the queue', (tester) async {
      final h = _harness();

      h.repository.isFailing = true;
      h.reporter.report(_report('Bad state: boom', kind: .flutter));
      await tester.pump();

      h.repository.isFailing = false;
      await tester.pump(ClientErrorReporter.retryPause);

      expect(h.repository.batches, hasLength(2));

      h.reporter.report(_report('Bad state: next', kind: .flutter));
      await tester.pump();

      expect(h.repository.batches.last.reports.map((r) => r.message), [
        'Bad state: next',
      ]);

      h.container.dispose();
    });
  });

  group('report()', () {
    /// It runs inside `FlutterError.onError` and `providerDidFail`; a throw
    /// would land in the handler that called it.
    testWidgets('never throws, even when the send does synchronously', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          clientErrorRepositoryProvider.overrideWith(
            (ref) => throw StateError('no repository'),
          ),
          maintenanceSignalProvider.overrideWith(
            () => _FixedSignal(const MaintenanceSignal()),
          ),
        ],
      );

      final reporter = container.read(clientErrorReporterProvider.notifier);

      expect(
        () => reporter.report(_report('Bad state: boom', kind: .flutter)),
        returnsNormally,
      );

      await tester.pump();
      container.dispose();
    });

    testWidgets('disposing cancels the pending flush', (tester) async {
      final h = _harness();

      h.reporter.report(_report('Bad state: boom'));
      h.container.dispose();
      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches, isEmpty);
    });
  });

  /// The gap EG-448 left: an ordinary report waits two seconds for company,
  /// and a user whose page is broken enough to reload does it inside those two
  /// seconds. The XHR dies with the page, so the report of the worst failures
  /// is the one that never arrives.
  group('the page going away', () {
    testWidgets('hands the queue to the browser instead of losing it', (
      tester,
    ) async {
      final h = _harness();

      h.reporter.report(_report('Bad state: boom'));
      h.reporter.flushBeforeUnload();

      expect(h.repository.beacons, hasLength(1));
      expect(
        h.repository.beacons.single.reports.single.message,
        'Bad state: boom',
      );

      // And it is not sent twice: the debounced flush behind it finds the
      // queue empty.
      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches, isEmpty);

      h.container.dispose();
    });

    testWidgets('sends nothing at all with an empty queue', (tester) async {
      final h = _harness();

      h.reporter.flushBeforeUnload();

      expect(h.repository.beacons, isEmpty);

      h.container.dispose();
    });

    testWidgets('leaves the reports queued when the browser refuses', (
      tester,
    ) async {
      // Off the web there is no beacon to send, and a page can spend its
      // budget; either way the ordinary flush still owns the queue.
      final h = _harness();

      h.repository.isBeaconRefused = true;

      h.reporter.report(_report('Bad state: boom'));
      h.reporter.flushBeforeUnload();
      await tester.pump(ClientErrorReporter.debounce);

      expect(h.repository.batches, hasLength(1));

      h.container.dispose();
    });

    testWidgets('never throws: it runs inside a browser event', (tester) async {
      final container = ProviderContainer(
        overrides: [
          clientErrorRepositoryProvider.overrideWith(
            (ref) => throw StateError('no repository'),
          ),
          maintenanceSignalProvider.overrideWith(
            () => _FixedSignal(const MaintenanceSignal()),
          ),
        ],
      );

      final reporter = container.read(clientErrorReporterProvider.notifier);

      expect(reporter.flushBeforeUnload, returnsNormally);

      await tester.pump();
      container.dispose();
    });
  });
}
