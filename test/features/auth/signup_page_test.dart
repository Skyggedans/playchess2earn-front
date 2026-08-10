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
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart';

GoRouter _buildRouter() => GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const SignUpPage())],
);

/// Counts OAuth starts and always fails, so a test can assert both *whether*
/// the flow ran and how the page reports a failure — without a browser.
class _FailingGoogleSignInRepository implements GoogleSignInRepository {
  int signInCount = 0;

  @override
  Future<(String, String?)> signIn() async {
    signInCount++;

    throw const NetworkException();
  }
}

/// Keeps [AuthController]'s token reload off `flutter_secure_storage`, which has
/// no platform channel under `flutter test`.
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

Future<void> _pump(
  WidgetTester tester,
  GoRouter router, {
  GoogleSignInRepository? googleRepository,
}) async {
  // Tall surface (width <= tablet keeps it single-column, no right rail) so the
  // whole form — including the consent boxes and CTA — is on-screen and tappable.
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        if (googleRepository != null) ...[
          googleSignInRepositoryProvider.overrideWithValue(googleRepository),
          tokenRepositoryProvider.overrideWithValue(_InMemoryTokenRepository()),
        ],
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
}

double _ctaOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.text('Create account'),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets('Create account CTA is gated on both consent checkboxes', (
    tester,
  ) async {
    await _pump(tester, _buildRouter());

    // Disabled → the pressable button renders at 45% opacity.
    expect(_ctaOpacity(tester), 0.45);

    await tester.tap(find.byType(ConsentCheckbox).at(0));
    await tester.pump();

    // One box is not enough.
    expect(_ctaOpacity(tester), 0.45);

    await tester.tap(find.byType(ConsentCheckbox).at(1));
    await tester.pump();

    expect(_ctaOpacity(tester), 1.0);
  });

  testWidgets('submitting an invalid e-mail surfaces the validator message', (
    tester,
  ) async {
    await _pump(tester, _buildRouter());

    // Enable the CTA so the tap runs form validation.
    await tester.tap(find.byType(ConsentCheckbox).at(0));
    await tester.tap(find.byType(ConsentCheckbox).at(1));
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'not-an-email');
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('Email should contain @ character'), findsOneWidget);
  });

  testWidgets('Google is gated on the consent boxes too', (tester) async {
    final googleRepository = _FailingGoogleSignInRepository();

    await _pump(tester, _buildRouter(), googleRepository: googleRepository);

    await tester.tap(find.text('Google'));
    await tester.pump();

    expect(
      find.text("Accept the Terms and confirm you're 18 or older to continue"),
      findsOneWidget,
    );
    expect(googleRepository.signInCount, 0);
  });

  testWidgets('Google starts the OAuth flow once both consents are given', (
    tester,
  ) async {
    final googleRepository = _FailingGoogleSignInRepository();

    await _pump(tester, _buildRouter(), googleRepository: googleRepository);

    await tester.tap(find.byType(ConsentCheckbox).at(0));
    await tester.tap(find.byType(ConsentCheckbox).at(1));
    await tester.pump();

    await tester.tap(find.text('Google'));
    await tester.pumpAndSettle();

    expect(googleRepository.signInCount, 1);

    // The flow ran and failed on the network — reported in the form banner, not
    // as the "not available yet" stub toast.
    expect(
      find.text('No connection. Check your internet and try again'),
      findsOneWidget,
    );
    expect(find.text("This sign-in method isn't available yet"), findsNothing);
  });
}
