import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/bootstrap.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_hooks.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/content_type_interceptor.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/utils/app_observer.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/auth/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/diagnostics/application/client_error_reporter.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';

/// Stands in for the auth feature's gateway; nothing is ever asked of it.
class _FakeSessionGateway implements SessionGateway {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// The diagnostics reporter, keeping what it is handed instead of posting it.
class _RecordingReporter extends ClientErrorReporter {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

FlutterErrorDetails _frameworkError() =>
    FlutterErrorDetails(exception: StateError('a framework error'));

DioException _status(int status, {Object? body}) {
  final options = RequestOptions(path: '/x');

  return DioException(
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

/// A JSON request answered with a page, as `ContentTypeInterceptor` rejects it.
DioException _htmlForJson() {
  final options = RequestOptions(path: '/lobby');

  return DioException(
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: 200),
    type: .badResponse,
    error: const HtmlResponse(contentType: 'text/html'),
  );
}

/// Not disposed, like the app's own root container: the root observer's
/// dispose log reads Talker from a container riverpod is already tearing down,
/// which riverpod refuses (see `app_observer_test.dart`).
ProviderContainer _container({List<Override> extraOverrides = const []}) =>
    createAppContainer(extraOverrides: extraOverrides);

void main() {
  group('createAppContainer', () {
    test('carries the observer and the retry rule main() runs with', () {
      final container = _container();

      expect(container.observers.whereType<AppObserver>(), hasLength(1));
      expect(container.retry, same(appRetry));
    });

    test('wires the neutral contracts to their features', () {
      final container = _container();

      expect(
        container.read(maintenanceReporterProvider),
        same(container.read(maintenanceSignalProvider.notifier)),
      );
      expect(
        container.read(clientErrorSinkProvider),
        same(container.read(clientErrorReporterProvider.notifier)),
      );
      expect(
        container.read(sessionGatewayProvider),
        same(container.read(authSessionGatewayProvider)),
      );
      expect(
        container.read(userRepositoryProvider),
        same(container.read(userUserRepositoryProvider)),
      );
    });

    test('extra overrides take effect behind the wiring', () {
      final gateway = _FakeSessionGateway();

      final container = _container(
        extraOverrides: [authSessionGatewayProvider.overrideWithValue(gateway)],
      );

      expect(container.read(sessionGatewayProvider), same(gateway));
    });

    test('an extra override of a wired provider is refused', () {
      expect(
        () => createAppContainer(
          extraOverrides: [
            sessionGatewayProvider.overrideWithValue(_FakeSessionGateway()),
          ],
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('appRetry', () {
    test('gives up at once on a client error', () {
      expect(appRetry(0, _status(404)), isNull);
      expect(appRetry(0, _status(400)), isNull);
    });

    test('gives up at once on a declared outage', () {
      expect(appRetry(0, _status(503, body: {'error': 'MAINTENANCE'})), isNull);
    });

    /// EG-369: an HTML-serving layer in front of the API path answers the
    /// same way however often it is asked, and a retry budget spent on it is
    /// the silent spinner the fix exists to remove.
    test('gives up at once on a page where JSON should be', () {
      expect(appRetry(0, _htmlForJson()), isNull);
    });

    test('backs off like the default on anything else', () {
      final error = _status(500);

      expect(appRetry(0, error), ProviderContainer.defaultRetry(0, error));
      expect(appRetry(0, _status(503)), isNotNull);
      expect(appRetry(2, Exception('x')), isNotNull);
    });
  });

  // Each test hands `FlutterError.onError` back to the binding BEFORE it
  // asserts: should the handler under test be Talker's, a failed expectation
  // would be reported into Talker and swallowed, and the test would hang
  // instead of failing.
  group('e2eOverrides', () {
    testWidgets(
      'without them, the app\'s Talker takes the binding\'s handler',
      (tester) async {
        final bindingHandler = FlutterError.onError;

        _container().listen(talkerProvider, (_, _) {});

        final handler = FlutterError.onError;

        FlutterError.onError = bindingHandler;

        expect(handler, isNot(same(bindingHandler)));
      },
    );

    testWidgets('with them, a framework error still reaches the binding', (
      tester,
    ) async {
      final bindingHandler = FlutterError.onError;

      _container(
        extraOverrides: e2eOverrides,
      ).listen(talkerProvider, (_, _) {});

      final handler = FlutterError.onError;

      FlutterError.reportError(_frameworkError());

      final seen = tester.takeException();

      FlutterError.onError = bindingHandler;

      expect(handler, same(bindingHandler));
      expect(seen, isA<StateError>());
    });

    testWidgets(
      'with them, the client-error hooks report and chain to the binding',
      (tester) async {
        final bindingHandler = FlutterError.onError;
        final previousPlatformOnError = PlatformDispatcher.instance.onError;

        addTearDown(
          () => PlatformDispatcher.instance.onError = previousPlatformOnError,
        );

        final reporter = _RecordingReporter();

        _container(
          extraOverrides: [
            ...e2eOverrides,
            clientErrorReporterProvider.overrideWith(() => reporter),
          ],
        ).read(clientErrorHooksProvider);

        FlutterError.reportError(_frameworkError());

        final seen = tester.takeException();

        FlutterError.onError = bindingHandler;

        expect(seen, isA<StateError>());
        expect(reporter.reports.map((r) => r.kind), [ClientErrorKind.flutter]);
      },
    );
  });

  test('buildApp puts the given container at the root', () {
    final container = _container();
    final app = buildApp(container);

    expect(app, isA<UncontrolledProviderScope>());
    expect((app as UncontrolledProviderScope).container, same(container));
    expect(app.child, isA<TranslationProvider>());
  });
}
