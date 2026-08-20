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
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/wallet_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signin_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_methods.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart';

/// Counts attempts and always fails, so a test can assert both *whether* the
/// flow ran and how the page reports the outcome — without a browser wallet.
class _FailingWalletSignInRepository implements WalletSignInRepository {
  _FailingWalletSignInRepository(this._error);

  final AuthException _error;

  int signInCount = 0;

  @override
  Future<(String, String?)> signIn() async {
    signInCount++;

    throw _error;
  }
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

Future<void> _pump(
  WidgetTester tester, {
  required Widget page,
  required _FailingWalletSignInRepository repository,
  bool hasWallet = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => page)],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        isWalletAvailableProvider.overrideWithValue(hasWallet),
        walletSignInRepositoryProvider.overrideWithValue(repository),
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
}

double _walletOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: find.byType(WalletButton),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

Future<void> _tapWallet(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('with no browser wallet the button is dead and says why', (
    tester,
  ) async {
    final repository = _FailingWalletSignInRepository(
      const WalletUnavailableException(),
    );

    await _pump(
      tester,
      page: const SignInPage(),
      repository: repository,
      hasWallet: false,
    );

    expect(find.text('No browser wallet detected'), findsOneWidget);
    expect(_walletOpacity(tester), 0.45);

    await _tapWallet(tester, 'Sign in with wallet');

    // Nothing was attempted — a disabled affordance that still fires is worse
    // than one that does nothing.
    expect(repository.signInCount, 0);
  });

  testWidgets(
    'a wallet that is present starts the flow and reports a refusal',
    (tester) async {
      final repository = _FailingWalletSignInRepository(
        const WalletProviderException('nope'),
      );

      await _pump(tester, page: const SignInPage(), repository: repository);

      expect(find.text('No browser wallet detected'), findsNothing);

      await _tapWallet(tester, 'Sign in with wallet');

      expect(repository.signInCount, 1);
      expect(
        find.text('Your wallet refused the request. Please try again.'),
        findsOneWidget,
      );
    },
  );

  /// The highest-value case here. Declining in MetaMask is a decision, and
  /// shaking the form and showing a red banner over it reads as a malfunction.
  testWidgets('declining the signature says nothing at all', (tester) async {
    final repository = _FailingWalletSignInRepository(
      const WalletSignatureRejectedException(),
    );

    await _pump(tester, page: const SignInPage(), repository: repository);
    await _tapWallet(tester, 'Sign in with wallet');

    expect(repository.signInCount, 1);
    expect(find.byType(WalletButton), findsOneWidget);
    // No banner of any kind.
    expect(
      find.textContaining('wallet', findRichText: true).evaluate().where((e) {
        final widget = e.widget;

        return widget is Text && (widget.data ?? '').contains('refused');
      }),
      isEmpty,
    );
    // And the button is live again rather than stuck spinning.
    expect(_walletOpacity(tester), 1.0);
  });

  testWidgets('an open wallet prompt is named, not retried blindly', (
    tester,
  ) async {
    final repository = _FailingWalletSignInRepository(
      const WalletRequestPendingException(),
    );

    await _pump(tester, page: const SignInPage(), repository: repository);
    await _tapWallet(tester, 'Sign in with wallet');

    expect(
      find.text('Check your wallet — a request is already open there.'),
      findsOneWidget,
    );
  });

  testWidgets('signing up with a wallet is gated on both consent boxes', (
    tester,
  ) async {
    final repository = _FailingWalletSignInRepository(
      const WalletProviderException('nope'),
    );

    await _pump(tester, page: const SignUpPage(), repository: repository);

    await _tapWallet(tester, 'Sign up with wallet');

    // A one-tap method must not be the way around the Terms and the 18+ box.
    expect(repository.signInCount, 0);
    expect(
      find.text("Accept the Terms and confirm you're 18 or older to continue"),
      findsOneWidget,
    );

    await tester.tap(find.byType(ConsentCheckbox).at(0));
    await tester.tap(find.byType(ConsentCheckbox).at(1));
    await tester.pump();

    await _tapWallet(tester, 'Sign up with wallet');

    expect(repository.signInCount, 1);
  });
}
