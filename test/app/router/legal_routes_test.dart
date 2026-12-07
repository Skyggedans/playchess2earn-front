import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/geo/integration/pages.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/legal/integration/pages.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

final _lockedUser = User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: DateTime(2026, 6, 12),
  ),
);

/// The app's own route table at [location], behind the app's own walls: a
/// visitor whose region is blocked, signed in as [user] (or signed out).
Future<void> _pump(WidgetTester tester, String location, {User? user}) async {
  tester.view.physicalSize = const Size(1200, 1400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: location,
    routes: $appRoutes,
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        geoStatusProvider.overrideWith(
          (ref) => Future.value(
            const GeoStatus(
              decision: .blocked,
              countryCode: 'US',
              countryName: 'United States',
              freePlayAvailable: false,
            ),
          ),
        ),
        maintenanceStatusProvider.overrideWith(
          (ref) => Completer<MaintenanceStatus>().future,
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

void main() {
  // The legal pages are a deferred part (EG-880); the VM wants it loaded.
  setUpAll(preloadDeferredPages);

  test('the two documents have addresses of their own', () {
    expect(const TermsRoute().location, '/terms');
    expect(const PrivacyRoute().location, '/privacy');
  });

  testWidgets('/terms opens the terms, even from behind the geo wall', (
    tester,
  ) async {
    await _pump(tester, '/terms');

    expect(find.byType(TermsPage), findsOneWidget);
    expect(find.byType(GeoBlockPage), findsNothing);
  });

  testWidgets('/privacy opens the privacy policy, even from behind the wall', (
    tester,
  ) async {
    await _pump(tester, '/privacy');

    expect(find.byType(PrivacyPage), findsOneWidget);
    expect(find.byType(GeoBlockPage), findsNothing);
  });

  // One pump per test: the route table's navigators carry app-wide global
  // keys, so two routers cannot share one test.
  for (final (location, page) in const [
    ('/terms', TermsPage),
    ('/privacy', PrivacyPage),
  ]) {
    testWidgets('a locked player can still read $location', (tester) async {
      await _pump(tester, location, user: _lockedUser);

      expect(find.byType(page), findsOneWidget);
    });
  }

  group('resolveRedirect', () {
    for (final location in const ['/terms', '/privacy']) {
      test('a signed-out visitor reads $location without signing in', () {
        expect(
          resolveRedirect(
            location: location,
            isLoading: false,
            isSignedIn: false,
            needsOnboarding: false,
          ),
          isNull,
        );
      });

      test('the onboarding gate never takes $location away', () {
        // The sign-up form links to both, and somebody mid-onboarding must
        // still be able to read what they have just agreed to.
        expect(
          resolveRedirect(
            location: location,
            isLoading: false,
            isSignedIn: true,
            needsOnboarding: true,
          ),
          isNull,
        );
      });
    }
  });
}
