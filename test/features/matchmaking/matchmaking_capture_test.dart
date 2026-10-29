import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/pages/matchmaking_page.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

/// A Full search is reached from the Find an opponent click, which asked for
/// the screen, the camera and the microphone and left the grant pending. The
/// search declares what was granted, holds the grant while it looks, and hands
/// it to the game it finds.
class _Harness {
  _Harness(this.container, this.router, this.devices, this.repository);

  final ProviderContainer container;
  final GoRouter router;
  final FakeCaptureDevices devices;
  final _Repository repository;

  CaptureGrant? get grant => container.read(captureGrantProvider);

  String get location => router.routerDelegate.currentConfiguration.uri.path;

  /// Whether every track the click was granted has been handed back.
  bool get isEveryTrackStopped =>
      devices.opened.isNotEmpty &&
      devices.opened.values.every(devices.isStopped);

  /// Whether the track the click was granted for [source] was handed back.
  bool isStopped(CaptureSource source) =>
      devices.isStopped(devices.opened[source]!);
}

Game _draft({required bool isRecordable}) => Game.defaults().copyWith(
  bet: Money.fromNum(5, isoCode: 'USDT'),
  recordable: isRecordable,
);

/// Opens the search page the way the form hands off to it: the draft in the
/// form's keeping and, for a Full draft, the grant asked for in the click —
/// already held for [heldFor] when a seat took it before the page opened.
Future<_Harness> _pump(
  WidgetTester tester, {
  bool isRecordable = true,
  bool isGrantAsked = true,
  CaptureSeat? heldFor,
  _Repository? repository,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final devices = FakeCaptureDevices();
  final search = repository ?? _Repository();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _user),
      captureDevicesRepositoryProvider.overrideWithValue(devices),
      matchmakingRepositoryProvider.overrideWithValue(search),
      matchmakingUpdatesRepositoryProvider.overrideWithValue(search),
      newGameDraftProvider.overrideWith(
        () => _FixedDraft(_draft(isRecordable: isRecordable)),
      ),
    ],
  );

  addTearDown(container.dispose);

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  if (isGrantAsked) {
    final grants = container.read(captureGrantProvider.notifier);

    await grants.request();

    if (heldFor != null) grants.holdFor(heldFor);
  }

  final router = GoRouter(
    initialLocation: '/play',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('the form')),
      ),
      GoRoute(
        path: '/play',
        builder: (_, _) => const Scaffold(body: MatchmakingPage()),
      ),
      GoRoute(
        path: '/:id',
        builder: (_, state) =>
            Scaffold(body: Text('the game ${state.pathParameters['id']}')),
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

  return _Harness(container, router, devices, search);
}

/// Lets the server's answers, a navigation and a snack's slide-in land. The
/// search ring spins for ever, so nothing here ever settles on its own.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

void main() {
  final capture = t.recording.capture;

  testWidgets(
    'a Full search declares the screen and holds the grant for the search',
    (tester) async {
      final app = await _pump(tester);

      expect(app.repository.started, const <bool?>[true]);
      expect(app.grant?.seat, const CaptureSeat.searching());
    },
  );

  testWidgets(
    'a Full draft that reached the search without a grant goes home and says why',
    (tester) async {
      final app = await _pump(tester, isGrantAsked: false);

      expect(app.repository.started, isEmpty);
      expect(app.location, '/');
      expect(find.text(t.matchmaking.errors.captureNeeded), findsOneWidget);
    },
  );

  testWidgets('a search the server refused lets the pending grant go', (
    tester,
  ) async {
    final app = await _pump(
      tester,
      repository: _Repository(failure: Exception('rejected')),
    );

    expect(app.repository.started, hasLength(1));
    expect(app.isEveryTrackStopped, isTrue);
    expect(app.grant, isNull);
  });

  testWidgets('FULL_TABLE_HELD on the search is said in its own words', (
    tester,
  ) async {
    await _pump(tester, repository: _Repository(failure: fullTableHeldError()));

    expect(find.text(capture.fullTableHeld), findsOneWidget);
    expect(find.text(t.matchmaking.errors.failed), findsNothing);
  });

  testWidgets('a matched search hands the grant to its game', (tester) async {
    final app = await _pump(tester);

    app.repository.push(const MatchmakingState(phase: .matched, gameId: 'g5'));
    await _settle(tester);

    expect(app.location, '/g5');
    expect(app.grant?.seat, const CaptureSeat.seated('g5'));
  });

  testWidgets('leaving the search lets the grant go', (tester) async {
    final app = await _pump(tester);

    await tester.tap(find.text(t.matchmaking.searching.cancel));
    await _settle(tester);

    expect(app.repository.cancels, 1);
    expect(app.location, '/');
    expect(app.isEveryTrackStopped, isTrue);
    expect(app.grant, isNull);
  });

  testWidgets(
    'a search that ended without this page leaving it lets the grant go',
    (tester) async {
      final app = await _pump(tester);

      // Canceled from another tab or device, or dropped by the server: the
      // push says the player is no longer searching.
      app.repository.push(MatchmakingState.idle);
      await _settle(tester);

      expect(app.repository.cancels, 0);
      expect(app.isEveryTrackStopped, isTrue);
      expect(app.grant, isNull);

      // The next Full table is asked for, not refused as one already held.
      final next = await app.container
          .read(captureGrantProvider.notifier)
          .request();

      expect(next, isA<CaptureGranted>());
    },
  );

  testWidgets(
    'a grant held for a search the server no longer has is let go when the page finds none',
    (tester) async {
      // The search ran on behind the page and ended elsewhere while nothing
      // listened; the browser's back button returns to the page.
      final app = await _pump(tester, heldFor: const .searching());

      expect(app.repository.started, isEmpty);
      expect(app.location, '/');
      expect(app.isEveryTrackStopped, isTrue);
      expect(app.grant, isNull);
    },
  );

  testWidgets('a search whose screen share stopped goes home', (tester) async {
    final app = await _pump(tester);

    app.devices.endScreen();
    await _settle(tester);

    expect(app.repository.cancels, 1);
    expect(app.location, '/');
    expect(app.grant, isNull);
  });

  testWidgets('leaving before the search starts lets the pending grant go', (
    tester,
  ) async {
    // The server has not said yet whether a search is already running, so the
    // page still shows its spinner when the player backs out.
    final app = await _pump(
      tester,
      repository: _Repository(current: Completer<MatchmakingState>()),
    );

    expect(app.grant?.seat, const CaptureSeat.pending());

    app.router.go('/');
    await _settle(tester);

    expect(app.repository.started, isEmpty);
    expect(app.isEveryTrackStopped, isTrue);
    expect(app.grant, isNull);
  });

  testWidgets(
    'a recorded search already under way holds the grant the click left pending and starts no other',
    (tester) async {
      // A reload let the search's own grant go while the server kept looking;
      // Find an opponent on the form asked again, and the page finds the
      // search still running.
      final app = await _pump(
        tester,
        repository: _Repository(
          current: Completer<MatchmakingState>()..complete(_searching),
        ),
      );

      expect(app.repository.started, isEmpty);
      expect(app.grant?.seat, const CaptureSeat.searching());

      // A search keeps the screen alone, as one this page started does.
      expect(app.isStopped(.camera), isTrue);
      expect(app.isStopped(.microphone), isTrue);
      expect(app.isStopped(.screen), isFalse);
    },
  );

  testWidgets(
    'an unrecorded search already under way lets the pending grant go',
    (tester) async {
      // An Off search was left running behind the page; the form was switched
      // to Full and Find an opponent asked for the capture on the way back.
      final app = await _pump(
        tester,
        repository: _Repository(
          current: Completer<MatchmakingState>()..complete(_unrecorded),
        ),
      );

      expect(app.repository.started, isEmpty);
      expect(app.isEveryTrackStopped, isTrue);
      expect(app.grant, isNull);
    },
  );

  testWidgets(
    'a recorded search found matched on arrival hands the pending grant to its game',
    (tester) async {
      final app = await _pump(
        tester,
        repository: _Repository(
          current: Completer<MatchmakingState>()
            ..complete(_searching.copyWith(phase: .matched, gameId: 'g7')),
        ),
      );

      expect(app.repository.started, isEmpty);
      expect(app.location, '/g7');
      expect(app.grant?.seat, const CaptureSeat.seated('g7'));
    },
  );

  testWidgets('an Off search declares nothing and holds nothing', (
    tester,
  ) async {
    final app = await _pump(tester, isRecordable: false, isGrantAsked: false);

    expect(app.repository.started, const <bool?>[null]);
    expect(app.devices.asked, isEmpty);
    expect(app.grant, isNull);
  });
}

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);

final _searching = MatchmakingState(
  phase: .searching,
  criteria: MatchmakingCriteria(
    bet: Money.fromNum(5, isoCode: 'USDT'),
    variant: .classic,
    timeLimit: .limited,
    side: .random,
    time: const Duration(minutes: 10),
    timeIncrement: const Duration(seconds: 1),
    recordable: true,
  ),
  pool: const MatchmakingPoolStats(searching: 1),
);

final _unrecorded = _searching.copyWith(
  criteria: _searching.criteria!.copyWith(recordable: false),
);

/// The form's draft, fixed for the test rather than seeded from the region.
class _FixedDraft extends NewGameDraft {
  _FixedDraft(this._draft);

  final Game _draft;

  @override
  Game build() => _draft;
}

/// Both halves of the matchmaking repository, recording what the page asked.
///
/// A [failure] fails every search, the way a server refusal stays a refusal.
class _Repository
    implements MatchmakingRepository, MatchmakingUpdatesRepository {
  _Repository({this._failure, this._current});

  final Object? _failure;

  /// Holds the server's "where am I?" answer until the test completes it.
  final Completer<MatchmakingState>? _current;

  final _pushes = StreamController<MatchmakingState>.broadcast();

  /// The screen each search declared, in the order they were started.
  final List<bool?> started = [];

  int cancels = 0;

  void push(MatchmakingState state) => _pushes.add(state);

  @override
  Future<MatchmakingState> current() =>
      _current?.future ?? Future.value(MatchmakingState.idle);

  @override
  Future<MatchmakingState> startSearch(
    Game draft, {
    bool? screenCapable,
  }) async {
    started.add(screenCapable);

    if (_failure case final failure?) throw failure;

    return _searching;
  }

  @override
  Stream<MatchmakingState> watchState(int userId) => _pushes.stream;

  @override
  Future<MatchmakingState> cancelSearch() async {
    cancels++;

    return MatchmakingState.idle;
  }

  @override
  Future<MatchmakingState> accept(String pairingId) async =>
      MatchmakingState.idle;

  @override
  Future<MatchmakingState> decline(String pairingId) async =>
      MatchmakingState.idle;
}
