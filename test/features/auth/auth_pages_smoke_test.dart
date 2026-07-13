import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/reset_password_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signin_page.dart';

Future<void> _pumpPage(WidgetTester tester, Widget page) async {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => page)],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [routerProvider.overrideWithValue(router)],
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
}

void main() {
  testWidgets('SignInPage renders its heading and CTA', (tester) async {
    await _pumpPage(tester, const SignInPage());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('e-mail and password fields render at the same height', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _pumpPage(tester, const SignInPage());

    final fields = find.byType(TextField);

    expect(fields, findsNWidgets(2));

    // The password field's eye suffix must not make it taller than the e-mail
    // field — all single-line inputs share one height.
    expect(
      tester.getSize(fields.at(0)).height,
      tester.getSize(fields.at(1)).height,
    );
  });

  testWidgets('ForgotPasswordPage renders the request step', (tester) async {
    await _pumpPage(tester, const ForgotPasswordPage());

    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.text('Send reset link'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ResetPasswordPage renders the new-password form', (
    tester,
  ) async {
    await _pumpPage(tester, const ResetPasswordPage(token: 'test-token'));

    expect(find.text('Set a new password'), findsOneWidget);
    expect(find.text('Set new password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
