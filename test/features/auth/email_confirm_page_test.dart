import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/confirm_email_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/resend_confirmation_use_case.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/email_confirm_page.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Drives the confirm outcome: [throwOnConfirm] makes the backend call fail
/// (an invalid/expired token), otherwise it succeeds. Resend always succeeds.
class _StubUserRepository implements UserRepository {
  _StubUserRepository({this.throwOnConfirm = false});

  final bool throwOnConfirm;

  @override
  Future<void> confirmEmail({required String token}) async {
    if (throwOnConfirm) {
      throw Exception('token not found');
    }
  }

  @override
  Future<void> resendConfirmation(String email) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Future<void> _pump(WidgetTester tester, {required bool throwOnConfirm}) async {
  // Tall, narrow surface: single column (no right rail), whole form on-screen.
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const EmailConfirmPage(token: 'tok-1'),
      ),
    ],
  );

  final repo = _StubUserRepository(throwOnConfirm: throwOnConfirm);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        confirmEmailUseCaseProvider.overrideWithValue(
          ConfirmEmailUseCase(userRepository: repo),
        ),
        resendConfirmationUseCaseProvider.overrideWithValue(
          ResendConfirmationUseCase(userRepository: repo),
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
}

/// Back is the browser button and the app bar arrow — never an in-page
/// "Back to sign in" link (EG-759).
const _backToSignIn = 'Back to sign in';

void main() {
  testWidgets('shows the verifying state before the confirm resolves', (
    tester,
  ) async {
    await _pump(tester, throwOnConfirm: false);

    expect(find.text('Verifying your email'), findsOneWidget);

    await tester.pumpAndSettle();
  });

  testWidgets('a successful confirm shows the verified state', (tester) async {
    await _pump(tester, throwOnConfirm: false);
    await tester.pumpAndSettle();

    expect(find.text('Email verified'), findsOneWidget);
    // The way on is the primary action, not a link back.
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text(_backToSignIn), findsNothing);
  });

  testWidgets('a failed confirm shows the expired dead-end', (tester) async {
    await _pump(tester, throwOnConfirm: true);
    await tester.pumpAndSettle();

    expect(find.text('That link has expired'), findsOneWidget);
    expect(find.text('Send a new link'), findsOneWidget);
    expect(find.text(_backToSignIn), findsNothing);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });

  testWidgets('resending from the expired state confirms the new link was sent', (
    tester,
  ) async {
    await _pump(tester, throwOnConfirm: true);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'me@x.com');
    await tester.pump();

    await tester.tap(find.text('Send a new link'));
    // The tap starts the async resend; a duration pump lets it resolve and the
    // tree swap to the sent state settle (whose resend cooldown Timer rules out
    // pumpAndSettle).
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.text(_backToSignIn), findsNothing);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });
}
