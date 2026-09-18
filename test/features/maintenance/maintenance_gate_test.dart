import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/maintenance/application/maintenance_provider.dart';
import 'package:playchess2earn/src/features/maintenance/integration/pages.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Pins the signal, so the gate is tested without the notifier's networking.
class _FixedSignal extends MaintenanceSignalNotifier {
  _FixedSignal(this._signal);

  final MaintenanceSignal _signal;

  @override
  MaintenanceSignal build() => _signal;
}

Future<void> _pump(
  WidgetTester tester, {
  String location = '/',
  MaintenanceSignal signal = const MaintenanceSignal(),
  AsyncValue<MaintenanceStatus> declared = const AsyncLoading(),
}) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
        maintenanceSignalProvider.overrideWith(() => _FixedSignal(signal)),
        maintenanceStatusProvider.overrideWith(
          (ref) => switch (declared) {
            AsyncData(:final value) => Future.value(value),
            AsyncError(:final error) => Future<MaintenanceStatus>.error(error),
            // Never completes -> the provider stays in AsyncLoading.
            _ => Completer<MaintenanceStatus>().future,
          },
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: MaintenanceGate(
            location: location,
            child: const Text('page body'),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('a healthy platform renders the app', (tester) async {
    await _pump(tester);

    expect(find.text('page body'), findsOneWidget);
    expect(find.byType(MaintenancePage), findsNothing);
  });

  testWidgets('a declared outage replaces the whole app', (tester) async {
    await _pump(
      tester,
      signal: const MaintenanceSignal(kind: MaintenanceKind.scheduled),
    );

    expect(find.byType(MaintenancePage), findsOneWidget);
    expect(find.text('page body'), findsNothing);
  });

  /// The startup path: a session that BEGINS inside a maintenance window must
  /// see the wall at once, not after four requests have failed.
  testWidgets('the startup status alone raises the wall', (tester) async {
    await _pump(
      tester,
      declared: const AsyncData(MaintenanceStatus(enabled: true)),
    );

    expect(find.byType(MaintenancePage), findsOneWidget);
  });

  testWidgets('a startup status saying "up" does not', (tester) async {
    await _pump(
      tester,
      declared: const AsyncData(MaintenanceStatus(enabled: false)),
    );

    expect(find.text('page body'), findsOneWidget);
  });

  /// The inverse of the geo wall, and the reason this gate is documented as
  /// failing closed: a status lookup that itself fails proves nothing on its
  /// own, so it must not raise the wall by itself either.
  testWidgets('a failed status lookup alone does not raise the wall', (
    tester,
  ) async {
    await _pump(
      tester,
      declared: AsyncError<MaintenanceStatus>(
        Exception('boom'),
        StackTrace.empty,
      ),
    );

    expect(find.text('page body'), findsOneWidget);
    expect(find.byType(MaintenancePage), findsNothing);
  });

  testWidgets('an unreachable platform replaces the app too', (tester) async {
    await _pump(
      tester,
      signal: const MaintenanceSignal(kind: MaintenanceKind.unreachable),
    );

    expect(find.byType(MaintenancePage), findsOneWidget);
  });

  /// Unlike the geo wall, nothing is exempt — there is no backend left to serve
  /// the pages an exemption would keep "reachable".
  testWidgets('the wall covers every route, auth flow and wallet included', (
    tester,
  ) async {
    for (final location in [
      '/',
      '/play',
      '/abc123',
      '/signin',
      '/@me/wallet',
      '/settings',
      '/welcome',
    ]) {
      await _pump(
        tester,
        location: location,
        signal: const MaintenanceSignal(kind: MaintenanceKind.scheduled),
      );

      expect(
        find.byType(MaintenancePage),
        findsOneWidget,
        reason: '$location should be walled',
      );
    }
  });

  /// The signal wins over the startup answer: it is the more recent evidence.
  testWidgets('a live signal outranks a stale "we are up"', (tester) async {
    await _pump(
      tester,
      signal: const MaintenanceSignal(kind: MaintenanceKind.scheduled),
      declared: const AsyncData(MaintenanceStatus(enabled: false)),
    );

    expect(find.byType(MaintenancePage), findsOneWidget);
  });

  /// Every test above builds the gate directly, which proves the gate works and
  /// nothing about it being mounted. This asserts the composition the shell
  /// actually uses — a regression that deleted the wall would otherwise pass the
  /// whole suite.
  group('the shell composition', () {
    testWidgets('puts the maintenance wall outside the other two gates', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith((ref) => Future.value(null)),
            geoStatusProvider.overrideWith(
              (ref) => Completer<GeoStatus>().future,
            ),
            maintenanceStatusProvider.overrideWith(
              (ref) => Completer<MaintenanceStatus>().future,
            ),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              theme: darkTheme,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: AppLocaleUtils.supportedLocales,
              home: RootShellRouteData.wrapGates(
                '/',
                null,
                const Text('page body'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byType(MaintenanceGate), findsOneWidget);
      expect(find.byType(GeoGate), findsOneWidget);
      expect(find.byType(LockGate), findsOneWidget);

      // Outermost: an outage outranks a jurisdiction wall and a lock, both of
      // which are statements about a product that is actually there.
      expect(
        find
            .ancestor(
              of: find.byType(GeoGate),
              matching: find.byType(MaintenanceGate),
            )
            .evaluate(),
        isNotEmpty,
      );
    });
  });
}
