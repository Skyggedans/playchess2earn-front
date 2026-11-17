import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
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

/// "Find a new game" after an abort goes home with the aborted game's own
/// terms on the form, whose Find an opponent asks for a Full search's screen,
/// camera and microphone in its own click. The card asks for nothing and
/// starts no search of its own (EG-764).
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

/// The card on its game's address, with the home page at `/` and the real
/// search page at `/play`.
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
    initialLocation: '/g1',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/g1',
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
  final findNewGame = t.game.result.findNewGame;

  for (final isRecordable in [true, false]) {
    final mode = isRecordable ? 'Full' : 'Off';

    testWidgets(
      'Find a new game after an aborted $mode game goes home with its terms on the form, asking for nothing and starting no search',
      (tester) async {
        final app = await _pump(tester, isRecordable: isRecordable);

        await tester.tap(find.text(findNewGame));
        await _settle(tester);

        final draft = app.container.read(newGameDraftProvider);

        expect(app.location, '/');
        expect(find.text('home'), findsOneWidget);
        expect(app.devices.asked, isEmpty);
        expect(app.repository.started, isEmpty);
        expect(app.grant, isNull);
        expect(draft.bet, _usdt('10'));
        expect(draft.recordable, isRecordable);
      },
    );
  }
}

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);
