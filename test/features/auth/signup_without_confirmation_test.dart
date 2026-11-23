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
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart';
import 'package:playchess2earn/src/features/shared/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Creates every account and answers "who am I" with a fixed player.
class _AcceptingUserRepository implements UserRepository {
  @override
  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) async {}

  @override
  Future<User> getCurrent() async =>
      const User(id: 7, email: 'alex@x.com', nickname: 'alex');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// Signs in, or refuses with [_refusal], and records what it was asked.
class _SignIn implements SignInRepository {
  _SignIn([this._refusal]);

  final AuthException? _refusal;
  final attempts = <(String, String)>[];

  @override
  Future<(String, String?)> signIn(String userName, String password) async {
    attempts.add((userName, password));

    final refusal = _refusal;

    if (refusal != null) throw refusal;

    return ('access', 'refresh');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _InMemoryTokenRepository implements TokenRepository {
  String? _accessToken;
  String? _refreshToken;

  @override
  Future<String?> get accessToken async => _accessToken;

  @override
  Future<String?> get refreshToken async => _refreshToken;

  @override
  Future<void> setAccessToken(String token) async => _accessToken = token;

  @override
  Future<void> setRefreshToken(String token) async => _refreshToken = token;

  @override
  Future<void> clearAccessToken() async => _accessToken = null;

  @override
  Future<void> clearRefreshToken() async => _refreshToken = null;

  @override
  Future<void> clearAllTokens() async {
    _accessToken = null;
    _refreshToken = null;
  }
}

Future<void> _signUp(WidgetTester tester, _SignIn signIn) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/signup',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('signed in')),
      ),
      GoRoute(path: '/signup', builder: (_, _) => const SignUpPage()),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        userRepositoryProvider.overrideWithValue(_AcceptingUserRepository()),
        signInRepositoryProvider.overrideWithValue(signIn),
        tokenRepositoryProvider.overrideWithValue(_InMemoryTokenRepository()),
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
}

/// What follows a created account (EG-726).
///
/// The page signs the player in with what they just typed. A server that does
/// not ask for the e-mail link lets them straight through; one that does
/// answers EMAIL_NOT_CONFIRMED, and the page shows "Verify your email" as it
/// always has.
void main() {
  testWidgets('an account that needs no confirmation is signed in at once', (
    tester,
  ) async {
    final signIn = _SignIn();

    await _signUp(tester, signIn);

    expect(signIn.attempts, [('alex@x.com', 'Str0ng!Pass9x')]);
    expect(find.text('signed in'), findsOneWidget);
  });

  testWidgets('an account that must confirm its e-mail is told to', (
    tester,
  ) async {
    await _signUp(tester, _SignIn(const EmailNotConfirmedException()));

    expect(find.text(t.auth.signUp.verifyTitle), findsOneWidget);
    expect(find.text('signed in'), findsNothing);
  });
}
