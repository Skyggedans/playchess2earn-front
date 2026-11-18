import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/resend_confirmation_use_case.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signin_page.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

import '../../support/patrol_config.dart';

/// Fails every sign-in with a chosen error, so a test can drive the page's
/// banner without a server.
class _FailingSignInRepository implements SignInRepository {
  _FailingSignInRepository(this._error);

  final AuthException _error;

  @override
  Future<(String, String?)> signIn(String userName, String password) async =>
      throw _error;

  @override
  Future<(String, String?)> refreshTokens({
    required String accessToken,
    required String refreshToken,
  }) async => throw _error;

  @override
  Future<void> signOut({String? accessToken, String? refreshToken}) async {}
}

/// The Google counterpart: the OAuth popup came back with a failure code.
class _FailingGoogleSignInRepository implements GoogleSignInRepository {
  _FailingGoogleSignInRepository(this._error);

  final AuthException _error;

  @override
  Future<(String, String?)> signIn() async => throw _error;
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

/// Records resend calls; everything else is out of scope for this page.
class _RecordingUserRepository implements UserRepository {
  final resent = <String>[];

  @override
  Future<void> resendConfirmation(String email) async => resent.add(email);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Future<PatrolTester> _pump(
  WidgetTester tester, {
  AuthException? error,
  AuthException? googleError,
  UserRepository? userRepository,
}) async {
  final $ = PatrolTester(tester: tester, config: patrolConfig);

  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const SignInPage())],
  );

  await $.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        if (error != null)
          signInRepositoryProvider.overrideWithValue(
            _FailingSignInRepository(error),
          ),
        if (googleError != null)
          googleSignInRepositoryProvider.overrideWithValue(
            _FailingGoogleSignInRepository(googleError),
          ),
        tokenRepositoryProvider.overrideWithValue(_InMemoryTokenRepository()),
        if (userRepository != null)
          resendConfirmationUseCaseProvider.overrideWithValue(
            ResendConfirmationUseCase(userRepository: userRepository),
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

  await $.pump();

  return $;
}

/// Types a password sign-in and sends it, by the keys the e2e test uses.
Future<void> _submit(PatrolTester $) async {
  await $(E2eKeys.signInEmail).enterText('alex@x.com');
  await $(E2eKeys.signInPassword).enterText('Str0ngPass');
  await $(E2eKeys.signInSubmit).tap();
}

void main() {
  testWidgets('the form carries the keys the e2e test signs in with', (
    tester,
  ) async {
    final $ = await _pump(tester);

    expect($(E2eKeys.signInEmail).$(TextFormField), findsOneWidget);
    expect($(E2eKeys.signInPassword).$(TextFormField), findsOneWidget);
    expect($(E2eKeys.signInSubmit).$('Sign in'), findsOneWidget);
  });

  testWidgets('a rejected password says so, and offers nothing to re-send', (
    tester,
  ) async {
    final $ = await _pump(tester, error: const InvalidCredentialsException());

    await _submit($);

    expect($('Incorrect e-mail or password'), findsOneWidget);
    expect($('Send the link again'), findsNothing);
  });

  testWidgets('an unconfirmed address offers a fresh link instead of a retry', (
    tester,
  ) async {
    final $ = await _pump(tester, error: const EmailNotConfirmedException());

    await _submit($);

    expect(
      $('Confirm your e-mail to sign in. We sent a link when you signed up.'),
      findsOneWidget,
    );
    expect($('Send the link again'), findsOneWidget);
  });

  testWidgets('re-sending mails the address that was typed', (tester) async {
    final userRepository = _RecordingUserRepository();

    final $ = await _pump(
      tester,
      error: const EmailNotConfirmedException(),
      userRepository: userRepository,
    );

    await _submit($);
    await $('Send the link again').tap();

    expect(userRepository.resent, ['alex@x.com']);
    expect($('Sent. Check your inbox — and your spam folder.'), findsOneWidget);
    // The offer is spent: leaving it live invites a second, pointless request.
    expect($('Send the link again'), findsNothing);
  });

  testWidgets('a closed account says so, with nothing to retype or re-send', (
    tester,
  ) async {
    final $ = await _pump(tester, error: const AccountDisabledException());

    await _submit($);

    expect(
      $("This account has been closed. Contact support if that's unexpected."),
      findsOneWidget,
    );
    expect($('Send the link again'), findsNothing);
  });

  testWidgets('an offline attempt blames the connection, not the password', (
    tester,
  ) async {
    final $ = await _pump(tester, error: const NetworkException());

    await _submit($);

    expect(
      $('No connection. Check your internet and try again'),
      findsOneWidget,
    );
  });

  // The address is unverified on Google's side, not ours: there is no link of
  // ours to re-send, so the affordance for EmailNotConfirmedException must not
  // show up here.
  testWidgets('an unverified Google e-mail says so, with nothing to re-send', (
    tester,
  ) async {
    final $ = await _pump(
      tester,
      googleError: const ProviderEmailNotVerifiedException(),
    );

    await $('Google').tap();

    expect(
      $(
        "Google hasn't verified the e-mail on that account. "
        'Verify it with Google first, or sign in another way.',
      ),
      findsOneWidget,
    );
    expect($('Send the link again'), findsNothing);
  });

  testWidgets('a rejected password must outline both fields red until either '
      'is edited', (tester) async {
    final $ = await _pump(tester, error: const InvalidCredentialsException());

    expect(_isOutlinedRed(tester, E2eKeys.signInEmail), isFalse);
    expect(_isOutlinedRed(tester, E2eKeys.signInPassword), isFalse);

    await _submit($);

    expect(_isOutlinedRed(tester, E2eKeys.signInEmail), isTrue);
    expect(_isOutlinedRed(tester, E2eKeys.signInPassword), isTrue);

    await $(E2eKeys.signInPassword).enterText('Str0ngPass2');

    expect(_isOutlinedRed(tester, E2eKeys.signInEmail), isFalse);
    expect(_isOutlinedRed(tester, E2eKeys.signInPassword), isFalse);
  });

  testWidgets('a refusal that is not about the fields outlines neither', (
    tester,
  ) async {
    final $ = await _pump(tester, error: const NetworkException());

    await _submit($);

    expect(_isOutlinedRed(tester, E2eKeys.signInEmail), isFalse);
    expect(_isOutlinedRed(tester, E2eKeys.signInPassword), isFalse);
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
