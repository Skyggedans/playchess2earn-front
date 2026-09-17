import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/utils/app_observer.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:talker/talker.dart';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

DioException _failure(int status) {
  final options = RequestOptions(path: '/game/9je9uqI5');

  return DioException(
    requestOptions: options,
    type: .badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: status),
  );
}

/// A container observed the way `main()` observes it, with a quiet Talker
/// and no retries — a retry would re-run the failing build on a timer.
///
/// Not disposed: the observer's dispose log reads Talker from the container
/// while riverpod is tearing it down, which riverpod refuses. The app never
/// disposes its root container either, and nothing here holds a resource.
({ProviderContainer container, _RecordingSink sink}) _harness() {
  final sink = _RecordingSink();

  final container = ProviderContainer(
    observers: [AppObserver()],
    retry: (_, _) => null,
    overrides: [
      clientErrorSinkProvider.overrideWithValue(sink),
      talkerProvider.overrideWithValue(
        Talker(settings: TalkerSettings(enabled: false)),
      ),
    ],
  );

  return (container: container, sink: sink);
}

/// Reads [provider], which is expected to fail; the failure itself is the
/// observer's business, not the test's.
void _readFailing(ProviderContainer container, Provider<int> provider) {
  try {
    container.read(provider);
  } catch (_) {
    // Expected.
  }
}

void main() {
  test('a provider that throws is reported under its name', () {
    final h = _harness();
    final broken = Provider<int>(
      (ref) => throw StateError('boom'),
      name: 'brokenProvider',
    );

    _readFailing(h.container, broken);

    final report = h.sink.reports.single;

    expect(report.kind, ClientErrorKind.provider);
    expect(report.message, 'Bad state: boom');
    expect(report.errorType, 'StateError');
    expect(report.source, 'brokenProvider');
    expect(report.stackTrace, isNotNull);
  });

  test('a nameless provider is reported under its description', () {
    final h = _harness();
    final broken = Provider<int>((ref) => throw StateError('boom'));

    _readFailing(h.container, broken);

    expect(h.sink.reports.single.source, isNotEmpty);
  });

  /// The root is a 404 — expected, not reported — and the dependent fails
  /// with riverpod's wrapper around it, which is the same non-event.
  test('an expected failure and its dependents produce nothing', () {
    final h = _harness();
    final source = Provider<int>((ref) => throw _failure(404));
    final dependent = Provider<int>((ref) => ref.watch(source) + 1);
    final grandchild = Provider<int>((ref) => ref.watch(dependent) + 1);

    _readFailing(h.container, grandchild);

    expect(h.sink.reports, isEmpty);
  });

  /// The Dio interceptor already reported the request, with the request.
  test('a transport failure is left to the interceptor', () {
    final h = _harness();
    final source = Provider<int>((ref) => throw _failure(500));

    _readFailing(h.container, source);

    expect(h.sink.reports, isEmpty);
  });

  /// One defect, however many providers watch the one that has it.
  test('a defect cascading into dependents is reported once', () {
    final h = _harness();
    final source = Provider<int>((ref) => throw StateError('boom'));
    final dependent = Provider<int>((ref) => ref.watch(source) + 1);

    _readFailing(h.container, dependent);

    expect(h.sink.reports, hasLength(1));
  });

  /// Every link, down to the repository a flush builds: a failure there would
  /// be reported into the reporter, whose next flush fails on it again.
  for (final name in const [
    'clientErrorSinkProvider',
    'clientErrorHooksProvider',
    'clientErrorReporterProvider',
    'clientErrorRepositoryProvider',
    'sendClientErrorsUseCaseProvider',
  ]) {
    test('the reporting chain ($name) failing is not reported into itself', () {
      final h = _harness();
      final broken = Provider<int>(
        (ref) => throw StateError('boom'),
        name: name,
      );

      _readFailing(h.container, broken);

      expect(h.sink.reports, isEmpty);
    });
  }
}
