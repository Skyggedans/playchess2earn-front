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

/// The account menu's wallet rows, as `ui.jsx`'s UserMenu draws them under
/// its first divider: Add funds, Withdraw and History, each opening its modal
/// over the page the menu was opened on.
class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => const User(id: 7, nickname: 'zoe');
}

Future<GoRouter> _openMenu(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  Widget page(String text) => Scaffold(body: Text(text));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Align(alignment: .topRight, child: UserAccountButton()),
        ),
      ),
      GoRoute(
        path: '/wallet/deposit',
        builder: (_, _) => page('the deposit modal'),
      ),
      GoRoute(
        path: '/wallet/withdraw',
        builder: (_, _) => page('the withdraw modal'),
      ),
      GoRoute(
        path: '/wallet/history',
        builder: (_, _) => page('the history modal'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_SignedIn.new),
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
  testWidgets('the menu offers Add funds, Withdraw and History', (
    tester,
  ) async {
    await _openMenu(tester);

    for (final key in [
      E2eKeys.userMenuAddFunds,
      E2eKeys.userMenuWithdraw,
      E2eKeys.userMenuWalletHistory,
    ]) {
      final row = find.byKey(key);

      expect(row, findsOneWidget);
      expect(tester.getSize(row).height, greaterThan(0));
    }

    expect(find.text('Add funds'), findsOneWidget);
    expect(find.text('Withdraw'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
  });

  for (final (key, location, text) in [
    (E2eKeys.userMenuAddFunds, '/wallet/deposit', 'the deposit modal'),
    (E2eKeys.userMenuWithdraw, '/wallet/withdraw', 'the withdraw modal'),
    (E2eKeys.userMenuWalletHistory, '/wallet/history', 'the history modal'),
  ]) {
    testWidgets('choosing ${key.value} opens $location', (tester) async {
      await _openMenu(tester);

      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();

      expect(find.text(text), findsOneWidget);
      expect(find.byKey(key), findsNothing);
    });
  }
}
