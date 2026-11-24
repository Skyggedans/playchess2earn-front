import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Whether the account menu offers the sponsor review page: administrators
/// only. The route is also hidden behind a not-found page, but a menu entry
/// that led there for everyone would tell every player the page exists.
class _SignedIn extends AuthController {
  _SignedIn(this._user);

  final User _user;

  @override
  FutureOr<User?> build() => _user;
}

/// Opens the menu of a signed-in [isAdmin] account and returns the router the
/// menu navigates with.
Future<GoRouter> _openMenu(WidgetTester tester, {required bool isAdmin}) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Align(alignment: .topRight, child: UserAccountButton()),
        ),
      ),
      GoRoute(
        path: '/admin/sponsors',
        builder: (_, _) => const Scaffold(body: Text('the review page')),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (_, _) => const Scaffold(body: Text('the roles page')),
      ),
      GoRoute(
        path: '/admin/kyc',
        builder: (_, _) => const Scaffold(body: Text('the identity queue')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(
          () => _SignedIn(User(id: 7, nickname: 'zoe', isAdmin: isAdmin)),
        ),
        routerProvider.overrideWith((ref) => router),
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
  await tester.pumpAndSettle();

  await tester.tap(find.text('zoe'));
  await tester.pumpAndSettle();

  return router;
}

void main() {
  testWidgets('an administrator\'s menu leads to the sponsor review', (
    tester,
  ) async {
    await _openMenu(tester, isAdmin: true);

    expect(find.byKey(E2eKeys.userMenuSponsorReview), findsOneWidget);
    expect(find.text('Sponsor review'), findsOneWidget);
  });

  testWidgets('a player\'s menu does not mention it', (tester) async {
    await _openMenu(tester, isAdmin: false);

    // The menu is open — the ordinary entries are there — and this one is not.
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(E2eKeys.userMenuSponsorReview), findsNothing);
    expect(find.text('Sponsor review'), findsNothing);
  });

  testWidgets('choosing it opens the review page', (tester) async {
    final router = await _openMenu(tester, isAdmin: true);

    await tester.tap(find.byKey(E2eKeys.userMenuSponsorReview));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/admin/sponsors',
    );
    expect(find.text('the review page'), findsOneWidget);
  });

  testWidgets('an administrator\'s menu leads to the user roles page', (
    tester,
  ) async {
    final router = await _openMenu(tester, isAdmin: true);

    expect(find.text('User roles'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.userMenuUserRoles));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/users');
    expect(find.text('the roles page'), findsOneWidget);
  });

  testWidgets('a player\'s menu has no user roles row', (tester) async {
    await _openMenu(tester, isAdmin: false);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(E2eKeys.userMenuUserRoles), findsNothing);
  });

  testWidgets('an administrator\'s menu leads to the identity review queue', (
    tester,
  ) async {
    final router = await _openMenu(tester, isAdmin: true);

    expect(find.text('Identity review'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.userMenuKycReview));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/kyc');
    expect(find.text('the identity queue'), findsOneWidget);
  });

  testWidgets('a player\'s menu has no identity review row', (tester) async {
    await _openMenu(tester, isAdmin: false);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(E2eKeys.userMenuKycReview), findsNothing);
  });
}
