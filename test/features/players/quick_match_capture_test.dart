import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/integration/pages.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/quick_match_card.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';
import '../../support/fake_matchmaking.dart';

/// Quick match on the Players page hands a freshly seeded draft to
/// the search page, which has no click of its own to ask for a capture in. A
/// staked draft is Full, so the button asks for the screen, the camera and the
/// microphone in its own click before it leaves.
class _Harness {
  _Harness(this.container, this.router, this.devices, this.repository);

  final ProviderContainer container;
  final GoRouter router;
  final FakeCaptureDevices devices;
  final FakeMatchmakingRepository repository;

  CaptureGrant? get grant => container.read(captureGrantProvider);

  String get location => router.routerDelegate.currentConfiguration.uri.path;
}

/// The card on `/players`, with the real search page at `/play`. A region that
/// [isRealMoneyAllowed] seeds a staked, and so Full, draft.
Future<_Harness> _pump(
  WidgetTester tester, {
  bool isRealMoneyAllowed = true,
  FakeCaptureDevices? devices,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final capture = devices ?? FakeCaptureDevices();
  final search = FakeMatchmakingRepository();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _user),
      isRealMoneyAllowedProvider.overrideWithValue(isRealMoneyAllowed),
      playersStatsProvider.overrideWith(
        (ref) async => const PlayersStats(total: 1308096, online: 308096),
      ),
      captureDevicesRepositoryProvider.overrideWithValue(capture),
      matchmakingRepositoryProvider.overrideWithValue(search),
      matchmakingUpdatesRepositoryProvider.overrideWithValue(search),
    ],
  );

  addTearDown(container.dispose);

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  final router = GoRouter(
    initialLocation: '/players',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('the form')),
      ),
      GoRoute(
        path: '/players',
        builder: (_, _) => const Scaffold(
          body: Center(child: SizedBox(width: 400, child: QuickMatchCard())),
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

  await _settle(tester);

  return _Harness(container, router, capture, search);
}

/// Lets the browser's and the server's answers, a navigation and a snack's
/// slide-in land. The pulse dot and the search ring both loop for ever, so
/// nothing here settles on its own.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

void main() {
  final capture = t.recording.capture;
  final cta = t.players.rail.quickCta;

  testWidgets(
    'Quick match on a staked draft asks in its click and searches with the screen declared',
    (tester) async {
      final app = await _pump(tester);

      await tester.tap(find.text(cta));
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
    'a source refused in the click keeps the player on the page, says which and how, and starts no search',
    (tester) async {
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(isCameraGranted: false),
      );

      await tester.tap(find.text(cta));
      await _settle(tester);

      expect(app.location, '/players');
      expect(app.repository.started, isEmpty);
      expect(
        find.textContaining(capture.requires(sources: capture.sourceCamera)),
        findsOneWidget,
      );
      expect(app.grant, isNull);
    },
  );

  testWidgets('a free draft asks for nothing and searches unrecorded', (
    tester,
  ) async {
    final app = await _pump(tester, isRealMoneyAllowed: false);

    await tester.tap(find.text(cta));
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
