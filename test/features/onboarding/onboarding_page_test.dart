import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/onboarding/application/onboarding_providers.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Records the wizard's completion call. Every other operation belongs to the
/// linking steps this test never reaches.
class _FakeOnboardingRepository implements OnboardingRepository {
  bool isCompleted = false;

  @override
  Future<OnboardingState> complete({
    StrengthLevel? level,
    required bool recordCamera,
    required bool recordScreen,
  }) async {
    // A real round trip, not an already-completed future: the controller must
    // still be usable when it lands. An auto-disposed one is gone by then, and
    // its post-call current-user refresh throws into the void.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    isCompleted = true;

    return const OnboardingState(completed: true, links: []);
  }

  @override
  Future<OnboardingState> getState() => throw UnimplementedError();

  @override
  Future<LinkedAccount> linkLichess() => throw UnimplementedError();

  @override
  Future<ChessComChallenge> startChessComLink(String username) =>
      throw UnimplementedError();

  @override
  Future<ChessComVerifyResult> verifyChessComLink() =>
      throw UnimplementedError();
}

/// Pumps the wizard on `/onboarding`, with marker pages for the destinations it
/// can send a finished player to, and lands on the final step.
Future<_FakeOnboardingRepository> _pumpLastStep(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final repository = _FakeOnboardingRepository();

  final router = GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('lobby')),
      ),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
      GoRoute(
        path: '/@me/:tab',
        builder: (_, state) =>
            Scaffold(body: Text('profile-tab:${state.pathParameters['tab']}')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        onboardingRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith((ref) async => null),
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

  // Jump straight to "Pick your first move".
  await tester.tap(find.text('Skip setup'));
  await tester.pumpAndSettle();

  return repository;
}

void main() {
  testWidgets('"Make a deposit" finishes the wizard and lands in the wallet', (
    tester,
  ) async {
    final repository = await _pumpLastStep(tester);

    // The deposit card hands the player to the real wallet, not to a bare
    // `/add-funds` dialog with no page under it.
    await tester.tap(find.text('Make a deposit'));
    await tester.pumpAndSettle();

    expect(repository.isCompleted, isTrue);
    expect(find.text('profile-tab:wallet'), findsOneWidget);
  });

  testWidgets('"I\'ll explore on my own" finishes the wizard and opens the '
      'lobby', (tester) async {
    final repository = await _pumpLastStep(tester);

    await tester.tap(find.textContaining('explore on my own'));
    await tester.pumpAndSettle();

    expect(repository.isCompleted, isTrue);
    expect(find.text('lobby'), findsOneWidget);
  });
}
