import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/onboarding/application/onboarding_providers.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Records the wizard's completion call. Every other operation belongs to the
/// linking steps this test never reaches.
class _FakeOnboardingRepository implements OnboardingRepository {
  bool isCompleted = false;

  /// How many completion calls fail before one goes through.
  int failuresLeft = 0;

  @override
  Future<OnboardingState> complete({StrengthLevel? level}) async {
    // A real round trip, not an already-completed future: the controller must
    // still be usable when it lands. An auto-disposed one is gone by then, and
    // its post-call current-user refresh throws into the void.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    if (failuresLeft > 0) {
      failuresLeft -= 1;

      throw Exception('server unavailable');
    }

    isCompleted = true;

    return const OnboardingState(completed: true, links: []);
  }

  /// Nothing linked: the wizard reads this on open to restore a link.
  @override
  Future<OnboardingState> getState() async =>
      const OnboardingState(completed: false, links: []);

  @override
  Future<LinkedAccount> linkLichess() => throw UnimplementedError();

  @override
  Future<ChessComChallenge> startChessComLink(String username) =>
      throw UnimplementedError();

  @override
  Future<ChessComVerifyResult> verifyChessComLink() =>
      throw UnimplementedError();
}

/// Records every settings write the wizard makes.
class _RecordingSettingsRepository implements SettingsRepository {
  final List<UserSettings> saved = [];

  @override
  Future<UserSettings> get() async => _stored;

  @override
  Future<UserSettings> update(UserSettings settings) async {
    saved.add(settings);

    return settings;
  }
}

const _channel = ChannelPrefs(push: true, email: false);

const _stored = UserSettings(
  premove: false,
  autoQueen: false,
  confirmResign: true,
  moveSounds: true,
  isShownToSpectators: false,
  pieceSet: .cburnett,
  boardTheme: .brown,
  challengePolicy: .everyone,
  messagePolicy: .friends,
  onlineVisibility: .friends,
  showRatings: true,
  notifications: NotificationPrefs(
    yourMove: _channel,
    friendChallenges: _channel,
    friendsSocial: _channel,
    tournamentStarting: _channel,
    pairings: _channel,
    stakeSettled: _channel,
    depositsWithdrawals: _channel,
    tribunal: _channel,
  ),
  weeklyDigest: false,
);

/// The player going through the wizard, signed in as onboarding always is:
/// signed out, no settings are fetched to write the switch into.
const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

typedef _Wizard = ({
  _FakeOnboardingRepository onboarding,
  _RecordingSettingsRepository settings,
});

/// Pumps the wizard on `/onboarding`, with marker pages for the destinations it
/// can send a finished player to, and lands on the final step.
Future<_Wizard> _pumpLastStep(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final onboarding = _FakeOnboardingRepository();
  final settings = _RecordingSettingsRepository();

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
        onboardingRepositoryProvider.overrideWith((ref) => onboarding),
        settingsRepositoryProvider.overrideWithValue(settings),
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

  // Jump straight to "Pick your first move".
  await tester.tap(find.text('Skip setup'));
  await tester.pumpAndSettle();

  return (onboarding: onboarding, settings: settings);
}

void main() {
  testWidgets('"Make a deposit" finishes the wizard and lands in the wallet', (
    tester,
  ) async {
    final wizard = await _pumpLastStep(tester);

    // The deposit card hands the player to the real wallet, not to a bare
    // `/add-funds` dialog with no page under it.
    await tester.tap(find.text('Make a deposit'));
    await tester.pumpAndSettle();

    expect(wizard.onboarding.isCompleted, isTrue);
    expect(find.text('profile-tab:wallet'), findsOneWidget);
  });

  testWidgets('"I\'ll explore on my own" finishes the wizard and opens the '
      'lobby', (tester) async {
    final wizard = await _pumpLastStep(tester);

    await tester.tap(find.textContaining('explore on my own'));
    await tester.pumpAndSettle();

    expect(wizard.onboarding.isCompleted, isTrue);
    expect(find.text('lobby'), findsOneWidget);
  });

  testWidgets('"Play a free game" opens the lobby with the form already on a '
      'free game', (tester) async {
    final wizard = await _pumpLastStep(tester);

    await tester.tap(find.text('Play a free game'));
    await tester.pumpAndSettle();

    final scope = ProviderScope.containerOf(tester.element(find.text('lobby')));

    expect(wizard.onboarding.isCompleted, isTrue);
    expect(scope.read(newGameDraftProvider).bet.isZero, isTrue);
    expect(scope.read(newGameDraftProvider).recordable, isFalse);
  });

  testWidgets('finishing onboarding with spectators allowed stores it', (
    tester,
  ) async {
    final wizard = await _pumpLastStep(tester);

    // Back to the fair-play step, turn the switch on, and on to the end.
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spectators can see me — Off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('explore on my own'));
    await tester.pumpAndSettle();

    expect(wizard.onboarding.isCompleted, isTrue);
    expect(wizard.settings.saved.single.isShownToSpectators, isTrue);
    // The PUT replaces the whole row: the rest goes out as stored.
    expect(
      wizard.settings.saved.single,
      _stored.copyWith(isShownToSpectators: true),
    );
    expect(find.text('lobby'), findsOneWidget);
  });

  testWidgets('finishing with the switch off writes no settings', (
    tester,
  ) async {
    final wizard = await _pumpLastStep(tester);

    await tester.tap(find.textContaining('explore on my own'));
    await tester.pumpAndSettle();

    expect(wizard.onboarding.isCompleted, isTrue);
    expect(wizard.settings.saved, isEmpty);
  });

  testWidgets('a failed finish must say so in the app\'s words and offer Try '
      'again, which finishes the wizard', (tester) async {
    final wizard = await _pumpLastStep(tester);

    wizard.onboarding.failuresLeft = 1;

    await tester.tap(find.textContaining('explore on my own'));
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong. Please retry.'), findsNothing);
    expect(
      find.text("We couldn't finish setting up your account."),
      findsOneWidget,
    );
    expect(find.text('lobby'), findsNothing);
    expect(wizard.onboarding.isCompleted, isFalse);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(wizard.onboarding.isCompleted, isTrue);
    expect(find.text('lobby'), findsOneWidget);
  });
}
