import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/bootstrap.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/utils/app_observer.dart';
import 'package:playchess2earn/src/features/auth/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/diagnostics/integration/providers.dart';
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

DioException _status(int status, {Object? body}) {
  final options = RequestOptions(path: '/x');

  return DioException(
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: status, data: body),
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

    test('backs off like the default on anything else', () {
      final error = _status(500);

      expect(appRetry(0, error), ProviderContainer.defaultRetry(0, error));
      expect(appRetry(0, _status(503)), isNotNull);
      expect(appRetry(2, Exception('x')), isNotNull);
    });
  });

  test('buildApp puts the given container at the root', () {
    final container = _container();
    final app = buildApp(container);

    expect(app, isA<UncontrolledProviderScope>());
    expect((app as UncontrolledProviderScope).container, same(container));
    expect(app.child, isA<TranslationProvider>());
  });
}
