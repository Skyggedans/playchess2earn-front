import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/zone_guard.dart';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// An unhandled Future error is reported to its zone a microtask or two
/// after it is created; three turns is plenty.
Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(3)) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('an error escaping a future is reported as uncaught', () async {
    final sink = _RecordingSink();

    runGuardedForClientErrors(() {
      unawaited(Future<void>.error(StateError('nobody awaited me')));
    }, sink: () => sink);

    await _settle();

    final report = sink.reports.single;

    expect(report.kind, ClientErrorKind.uncaught);
    expect(report.message, 'Bad state: nobody awaited me');
    expect(report.errorType, 'StateError');
    expect(report.source, isNull);
    expect(report.stackTrace, isNotNull);
  });

  /// A cancelled request leaking out of a disposed provider is the app's own
  /// doing, not a defect — the same verdict every other hook gives it.
  test('an expected error escaping a future is not reported', () async {
    final sink = _RecordingSink();

    runGuardedForClientErrors(() {
      unawaited(
        Future<void>.error(
          DioException(
            requestOptions: RequestOptions(path: '/lobby'),
            type: .cancel,
          ),
        ),
      );
    }, sink: () => sink);

    await _settle();

    expect(sink.reports, isEmpty);
  });

  test('an error thrown by the async body itself is reported', () async {
    final sink = _RecordingSink();

    runGuardedForClientErrors(() async {
      await Future<void>.delayed(Duration.zero);

      throw StateError('startup');
    }, sink: () => sink);

    await _settle();

    expect(sink.reports.single.message, 'Bad state: startup');
  });

  /// The container that owns the real sink is created inside the body; an
  /// error before that has nowhere to go but the console, and must not throw.
  test('an error before there is a sink is swallowed', () async {
    runGuardedForClientErrors(() {
      unawaited(Future<void>.error(StateError('too early')));
    }, sink: () => null);

    await _settle();
  });

  test('the sink is resolved per error, so a late one still hears', () async {
    final sink = _RecordingSink();
    ClientErrorSink? current;

    runGuardedForClientErrors(() async {
      unawaited(Future<void>.error(StateError('first')));
      await _settle();

      current = sink;
      unawaited(Future<void>.error(StateError('second')));
    }, sink: () => current);

    await _settle();
    await _settle();

    expect(sink.reports.map((r) => r.message), ['Bad state: second']);
  });
}
