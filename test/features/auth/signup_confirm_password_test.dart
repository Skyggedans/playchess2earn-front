import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signin_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart';

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));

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

Iterable<String> _hintsOf(WidgetTester tester, int index) =>
    tester
        .widget<EditableText>(find.byType(EditableText).at(index))
        .autofillHints ??
    const [];

/// The e-mail sign-up's second password box and the browser's password
/// manager (EG-793): a typo in a single box locked a new account out, and
/// Safari, seeing a password with no login beside it, asked for a username.
void main() {
  testWidgets('sign-up must ask for the password twice', (tester) async {
    await _pump(tester, const SignUpPage());

    expect(find.byKey(E2eKeys.signUpConfirmPassword), findsOneWidget);
    expect(find.byType(EditableText), findsNWidgets(4));
  });

  testWidgets('two different passwords must stop the account being created', (
    tester,
  ) async {
    await _pump(tester, const SignUpPage());

    final fields = find.byType(EditableText);

    await tester.enterText(fields.at(0), 'alex@x.com');
    await tester.enterText(fields.at(1), 'alexander');
    await tester.enterText(fields.at(2), 'Str0ng!Pass9x');
    await tester.enterText(fields.at(3), 'Str0ng!Pass9y');
    await tester.tap(find.byType(ConsentCheckbox).at(0));
    await tester.tap(find.byType(ConsentCheckbox).at(1));
    await tester.pump();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text("Passwords don't match yet."), findsOneWidget);
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('sign-up must hand the password manager one login form', (
    tester,
  ) async {
    await _pump(tester, const SignUpPage());

    expect(
      find.ancestor(
        of: find.byType(EditableText).at(2),
        matching: find.byType(AutofillGroup),
      ),
      findsOneWidget,
    );
    // The e-mail is what signs in, so it is the login the password is saved
    // under; the nickname must not be taken for it.
    expect(_hintsOf(tester, 0).first, AutofillHints.username);
    expect(
      _hintsOf(tester, 1),
      isNot(anyOf(contains(AutofillHints.username), contains('newUsername'))),
    );
    expect(_hintsOf(tester, 2), [AutofillHints.newPassword]);
    expect(_hintsOf(tester, 3), [AutofillHints.newPassword]);
  });

  testWidgets('sign-in must hand the password manager one login form', (
    tester,
  ) async {
    await _pump(tester, const SignInPage());

    expect(
      find.ancestor(
        of: find.byType(EditableText).last,
        matching: find.byType(AutofillGroup),
      ),
      findsOneWidget,
    );
  });
}
