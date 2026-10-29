import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/result_popup.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/integration/pages.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import '../../support/fake_capture.dart';
import '../../support/fake_matchmaking.dart';

/// "Find a new game" after an abort looks for a game on the aborted one's own
/// terms. The search page has no click of its own to ask for a capture in, so
/// a Full game's button asks for the screen, the camera and the microphone in
/// its own click before it leaves.
class _Harness {
  _Harness(this.container, this.router, this.devices, this.repository);

  final ProviderContainer container;
  final GoRouter router;
  final FakeCaptureDevices devices;
  final FakeMatchmakingRepository repository;

  CaptureGrant? get grant => container.read(captureGrantProvider);

  String get location => router.routerDelegate.currentConfiguration.uri.path;
}

Money _usdt(String amount) => Money.parse(amount, isoCode: 'USDT');

/// A staked game aborted before it started, played Full or Off.
GameState _aborted({required bool isRecordable}) => GameState(
  id: 'g1',
  receivedAt: DateTime.now(),
  ownSide: .white,
  conclusionReason: .aborted,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  status: .aborted,
  isSpectator: false,
  stakeAmount: _usdt('10'),
  rakeAmount: _usdt('0'),
  isSettled: true,
  lobbyGame: Game.defaults().copyWith(
    bet: _usdt('10'),
    recordable: isRecordable,
  ),
);

/// The card at `/`, with the real search page at `/play`.
Future<_Harness> _pump(
  WidgetTester tester, {
  bool isRecordable = true,
  FakeCaptureDevices? devices,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final capture = devices ?? FakeCaptureDevices();
  final search = FakeMatchmakingRepository();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _user),
      walletBalanceProvider.overrideWith(
        (ref) async => const WalletBalance(
          availableUsd: 115.5,
          pendingUsd: 0,
          currency: 'USD',
        ),
      ),
      isMoneyPlayBlockedProvider.overrideWithValue(false),
      isRealMoneyAllowedProvider.overrideWithValue(true),
      captureDevicesRepositoryProvider.overrideWithValue(capture),
      matchmakingRepositoryProvider.overrideWithValue(search),
      matchmakingUpdatesRepositoryProvider.overrideWithValue(search),
    ],
  );

  addTearDown(container.dispose);

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: ResultPopup(
            gameId: 'g1',
            gameState: _aborted(isRecordable: isRecordable),
            meIsOfferer: false,
            onDismiss: () {},
          ),
        ),
      ),
      GoRoute(
        path: '/play',
        builder: (_, _) => const Scaffold(body: MatchmakingPage()),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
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

  return _Harness(container, router, capture, search);
}

/// Lets the browser's and the server's answers, a navigation and a snack's
/// slide-in land. The search ring spins for ever, so nothing settles on its
/// own once the search page is up.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

void main() {
  final capture = t.recording.capture;
  final findNewGame = t.game.result.findNewGame;

  testWidgets(
    'Find a new game after an aborted Full game asks in its click and searches with the screen declared',
    (tester) async {
      final app = await _pump(tester);

      await tester.tap(find.text(findNewGame));
      await _settle(tester);

      expect(app.devices.asked, const [
        CaptureSource.screen,
        CaptureSource.camera,
        CaptureSource.microphone,
      ]);
      expect(app.location, '/play');
      expect(app.repository.started, const <bool?>[true]);
      expect(app.grant?.seat, const CaptureSeat.searching());
      expect(find.text(t.matchmaking.errors.captureNeeded), findsNothing);
    },
  );

  testWidgets(
    'a source refused in the click keeps the card, says which and how, and starts no search',
    (tester) async {
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(isCameraGranted: false),
      );

      await tester.tap(find.text(findNewGame));
      await _settle(tester);

      expect(app.location, '/');
      expect(find.text(findNewGame), findsOneWidget);
      expect(app.repository.started, isEmpty);
      expect(
        find.textContaining(capture.requires(sources: capture.sourceCamera)),
        findsOneWidget,
      );
      expect(app.grant, isNull);
    },
  );

  testWidgets('Find a new game after an aborted Off game asks for nothing', (
    tester,
  ) async {
    final app = await _pump(tester, isRecordable: false);

    await tester.tap(find.text(findNewGame));
    await _settle(tester);

    expect(app.devices.asked, isEmpty);
    expect(app.location, '/play');
    expect(app.repository.started, const <bool?>[null]);
    expect(app.grant, isNull);
  });
}

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);
