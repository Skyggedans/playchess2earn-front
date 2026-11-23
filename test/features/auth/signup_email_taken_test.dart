import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_banner.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart';
import 'package:playchess2earn/src/features/shared/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Refuses every new account with [_refusal], as the server does for an
/// address it already holds.
class _RefusingUserRepository implements UserRepository {
  _RefusingUserRepository(this._refusal);

  final AuthException _refusal;

  @override
  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) async => throw _refusal;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Future<GoRouter> _submit(WidgetTester tester, AuthException refusal) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/signup',
    routes: [
      GoRoute(path: '/signup', builder: (_, _) => const SignUpPage()),
      GoRoute(
        path: '/signin',
        builder: (_, _) => const Scaffold(body: Text('sign-in page')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        userRepositoryProvider.overrideWithValue(
          _RefusingUserRepository(refusal),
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

  final fields = find.byType(EditableText);

  await tester.enterText(fields.at(0), 'alex@x.com');
  await tester.enterText(fields.at(1), 'alexander');
  await tester.enterText(fields.at(2), 'Str0ng!Pass9x');
  await tester.enterText(fields.at(3), 'Str0ng!Pass9x');
  await tester.tap(find.byType(ConsentCheckbox).at(0));
  await tester.tap(find.byType(ConsentCheckbox).at(1));
  await tester.pump();
  await tester.tap(find.text('Create account'));
  await tester.pumpAndSettle();

  return router;
}

void main() {
  testWidgets('a taken e-mail must be said under the e-mail field, not in a '
      'banner over the form', (tester) async {
    await _submit(tester, const EmailAlreadyInUseException());

    final message = find.text('That e-mail is already registered.');

    expect(find.byType(AuthBanner), findsNothing);
    expect(message, findsOneWidget);

    // Under the e-mail box and above the next field, the username.
    final email = tester.getRect(find.byKey(E2eKeys.signUpEmail));
    final nickname = tester.getRect(find.byKey(E2eKeys.signUpNickname));
    final line = tester.getRect(message);

    expect(line.top, greaterThanOrEqualTo(email.top));
    expect(line.bottom, lessThanOrEqualTo(nickname.top));
  });

  testWidgets('the taken-e-mail line must still lead to sign-in', (
    tester,
  ) async {
    final router = await _submit(tester, const EmailAlreadyInUseException());

    await tester.tap(find.text('Sign in instead'));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/signin');
  });

  testWidgets('any other refusal keeps its banner', (tester) async {
    await _submit(tester, const NicknameAlreadyInUseException());

    expect(find.byType(AuthBanner), findsOneWidget);
    expect(find.text('That e-mail is already registered.'), findsNothing);
  });

  testWidgets('a taken e-mail must outline its field red until it is edited, '
      'and the line under it goes with it', (tester) async {
    await _submit(tester, const EmailAlreadyInUseException());

    expect(_isOutlinedRed(tester, E2eKeys.signUpEmail), isTrue);
    expect(_isOutlinedRed(tester, E2eKeys.signUpNickname), isFalse);

    await tester.enterText(find.byType(EditableText).at(0), 'alex2@x.com');
    await tester.pump();

    expect(_isOutlinedRed(tester, E2eKeys.signUpEmail), isFalse);
    expect(find.text('That e-mail is already registered.'), findsNothing);
  });

  testWidgets('a taken nickname must outline the nickname field red until it '
      'is edited', (tester) async {
    await _submit(tester, const NicknameAlreadyInUseException());

    expect(_isOutlinedRed(tester, E2eKeys.signUpNickname), isTrue);
    expect(_isOutlinedRed(tester, E2eKeys.signUpEmail), isFalse);

    await tester.enterText(find.byType(EditableText).at(1), 'alexander2');
    await tester.pump();

    expect(_isOutlinedRed(tester, E2eKeys.signUpNickname), isFalse);
  });
}

/// Whether the box under [key] is drawn with the theme's error outline.
bool _isOutlinedRed(WidgetTester tester, Key key) {
  final decorator = tester.widget<InputDecorator>(
    find.descendant(of: find.byKey(key), matching: find.byType(InputDecorator)),
  );

  return decorator.decoration.enabledBorder ==
      darkTheme.inputDecorationTheme.errorBorder;
}
