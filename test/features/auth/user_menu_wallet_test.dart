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

/// The account menu's way to the money (EG-813): one Wallet row in place of
/// the Add funds, Withdraw and History rows it used to carry, opening the
/// profile's Wallet tab — whose balance card has both money actions and whose
/// cards hold the whole history.
class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => const User(id: 7, nickname: 'zoe');
}

/// The Wallet row's key, as `E2eKeys` publishes it to Patrol.
const _walletRow = ValueKey<String>('e2e-user-menu-wallet');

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
        path: '/@me/:tab',
        builder: (_, state) => page('the ${state.pathParameters['tab']} tab'),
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
  testWidgets('the menu offers one Wallet row and no separate money rows', (
    tester,
  ) async {
    await _openMenu(tester);

    final row = find.byKey(_walletRow);

    expect(row, findsOneWidget);
    expect(tester.getSize(row).height, greaterThan(0));
    expect(
      find.descendant(of: row, matching: find.text('Wallet')),
      findsOneWidget,
    );

    expect(find.text('Add funds'), findsNothing);
    expect(find.text('Withdraw'), findsNothing);
    expect(find.text('History'), findsNothing);
  });

  testWidgets('the Wallet row sits between Settings and Language', (
    tester,
  ) async {
    await _openMenu(tester);

    final wallet = tester.getRect(find.byKey(_walletRow));

    expect(tester.getRect(find.text('Settings')).top, lessThan(wallet.top));
    expect(
      tester.getRect(find.byKey(E2eKeys.userMenuLanguage)).top,
      greaterThan(wallet.top),
    );
  });

  testWidgets("choosing Wallet opens the profile's Wallet tab", (tester) async {
    final router = await _openMenu(tester);

    await tester.tap(find.byKey(_walletRow));
    await tester.pumpAndSettle();

    expect(find.text('the wallet tab'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/@me/wallet');
    expect(find.byKey(_walletRow), findsNothing);
  });
}
