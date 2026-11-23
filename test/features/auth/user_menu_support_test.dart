import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_support_chat.dart';

/// The account menu's way to the support chat — there on every page, the
/// game included, where the floating button is not.
class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => const User(id: 7, nickname: 'zoe');
}

void main() {
  testWidgets('Help & support opens the chat and closes the menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final chat = FakeSupportChat();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: Align(alignment: .topRight, child: UserAccountButton()),
          ),
        ),
      ],
    );

    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedIn.new),
          routerProvider.overrideWith((ref) => router),
          supportChatBridgeProvider.overrideWithValue(chat),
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

    expect(find.text('Help & support'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.userMenuSupport));
    await tester.pumpAndSettle();

    expect(chat.opened, [null]);
    expect(find.text('Help & support'), findsNothing);
  });
}
