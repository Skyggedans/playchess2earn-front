import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/change_password_use_case.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/reset_password_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signin_page.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Back is the browser button and the app bar arrow — never an in-page
/// "Back to sign in" link (EG-759).
const _backToSignIn = 'Back to sign in';

/// A reset link the server no longer honours.
class _ExpiredTokenRepository implements UserRepository {
  @override
  Future<void> changePassword({
    required String token,
    required String password,
  }) async {
    throw const ExpiredTokenException();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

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

  testWidgets('ForgotPasswordPage has no "Back to sign in" link', (
    tester,
  ) async {
    await _pumpPage(tester, const ForgotPasswordPage());

    expect(find.text(_backToSignIn), findsNothing);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });

  testWidgets('ResetPasswordPage renders the new-password form', (
    tester,
  ) async {
    await _pumpPage(tester, const ResetPasswordPage(token: 'test-token'));

    expect(find.text('Set a new password'), findsOneWidget);
    expect(find.text('Set new password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ResetPasswordPage has no "Back to sign in" link', (
    tester,
  ) async {
    await _pumpPage(tester, const ResetPasswordPage(token: 'test-token'));

    expect(find.text(_backToSignIn), findsNothing);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });

  testWidgets('an expired reset link offers to request a new one', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const ResetPasswordPage(token: 'dead-token'),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (_, _) => const Scaffold(body: Text('forgot-password')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routerProvider.overrideWithValue(router),
          changePasswordUseCaseProvider.overrideWithValue(
            ChangePasswordUseCase(userRepository: _ExpiredTokenRepository()),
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

    const password = 'Str0ng!Passw0rd';
    final fields = find.byType(TextField);

    await tester.enterText(fields.at(0), password);
    await tester.enterText(fields.at(1), password);
    await tester.pump();

    await tester.tap(find.text('Set new password'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This reset link has expired or is invalid. Request a new one.',
      ),
      findsOneWidget,
    );
    expect(find.text(_backToSignIn), findsNothing);

    await tester.tap(find.text('Request a new link'));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/forgot-password',
    );
  });
}
