import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/telegram/providers.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Inside the Telegram Mini App the account menu carries no way to money
/// (EG-849): no Wallet row and no Promotions row, whose campaigns pay cash.
class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => const User(id: 7, nickname: 'zoe');
}

Future<GoRouter> _openMenu(
  WidgetTester tester, {
  required bool isTelegramMiniApp,
}) async {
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
        isTelegramMiniAppProvider.overrideWithValue(isTelegramMiniApp),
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
  testWidgets('inside Telegram the menu has no Wallet and no Promotions row', (
    tester,
  ) async {
    await _openMenu(tester, isTelegramMiniApp: true);

    expect(find.byKey(E2eKeys.userMenuWallet), findsNothing);
    expect(find.byKey(E2eKeys.userMenuPromotions), findsNothing);
    expect(find.byKey(E2eKeys.userMenuLanguage), findsOneWidget);
  });

  testWidgets('outside Telegram both rows are there', (tester) async {
    await _openMenu(tester, isTelegramMiniApp: false);

    expect(find.byKey(E2eKeys.userMenuWallet), findsOneWidget);
    expect(find.byKey(E2eKeys.userMenuPromotions), findsOneWidget);
  });
}
