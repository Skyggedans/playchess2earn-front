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
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_nav.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Answers "what is already linked" with [_links] — the state a player who
/// linked an account, left the wizard and came back has on the server.
class _ResumingOnboardingRepository implements OnboardingRepository {
  _ResumingOnboardingRepository(this._links);

  final List<LinkedAccount> _links;

  @override
  Future<OnboardingState> getState() async =>
      OnboardingState(completed: false, links: _links);

  @override
  Future<OnboardingState> complete({StrengthLevel? level}) =>
      throw UnimplementedError();

  @override
  Future<LinkedAccount> linkLichess() => throw UnimplementedError();

  @override
  Future<ChessComChallenge> startChessComLink(String username) =>
      throw UnimplementedError();

  @override
  Future<ChessComVerifyResult> verifyChessComLink() =>
      throw UnimplementedError();
}

const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

const _lichess = LinkedAccount(
  platform: .lichess,
  username: 'magnus',
  verified: true,
  blitz: 2100,
  seedPreview: 1950,
  seedSpeed: 'BLITZ',
);

Future<void> _pump(WidgetTester tester, List<LinkedAccount> links) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        onboardingRepositoryProvider.overrideWith(
          (ref) => _ResumingOnboardingRepository(links),
        ),
        currentUserProvider.overrideWith((ref) async => _player),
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
}

bool _canContinue(WidgetTester tester) =>
    tester.widget<OnbNav>(find.byType(OnbNav)).isNextEnabled;

void main() {
  testWidgets('a wizard reopened after linking must show the linked account '
      'and its rating plate again', (tester) async {
    await _pump(tester, const [_lichess]);

    expect(
      find.text("magnus on Lichess · blitz 2100 → you'll start at 1950"),
      findsOneWidget,
    );
    // The imported rating is a strength on its own, as it was on the visit
    // that linked it: no self-assessment is needed to go on.
    expect(_canContinue(tester), isTrue);
  });

  testWidgets('a wizard with nothing linked must still ask for a level', (
    tester,
  ) async {
    await _pump(tester, const []);

    expect(find.textContaining('magnus'), findsNothing);
    expect(_canContinue(tester), isFalse);
  });

  testWidgets('an unverified link must not be restored as a linked account', (
    tester,
  ) async {
    await _pump(tester, [_lichess.copyWith(verified: false)]);

    expect(find.textContaining('magnus'), findsNothing);
  });
}
