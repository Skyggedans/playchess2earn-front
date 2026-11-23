// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

/// Join on a Rec row seats the player at a recorded table, so it asks for the
/// screen, the camera and the microphone in the click — the screen picker
/// needs the click's user activation — before the accept, and declares what
/// the browser can share. A refusal makes no call and leaves the row; a player
/// who already holds a recorded table is told so, by the client before any
/// prompt or by the server's 409 (GR-PRES-18).
Game _game(int index, {required bool isRecordable}) => Game.defaults().copyWith(
  id: 'g$index',
  creatorNickname: 'player$index',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  createdAt: DateTime.utc(2026, 10, 29, 11),
  position: index + 1,
  recordable: isRecordable,
);

/// A Rec row `g0` and an Off row `g1`.
final _rows = [_game(0, isRecordable: true), _game(1, isRecordable: false)];

Lobby _page(List<Game> games) => Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: games.lock,
    number: 0,
    totalPages: 1,
    totalElements: games.length,
  ),
);

/// Answers every read with the two rows and records every accept with the
/// screen it declared. A [_failure] is persistent: every accept throws it.
class _Repository implements LobbyRepository {
  _Repository({this._failure});

  final Object? _failure;

  /// Every accept the server got, with its `screenCapable`.
  final accepted = <(String, bool?)>[];

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async => owner == null ? _page(_rows) : _page([]);

  @override
  Future<Game> acceptGame(String id, {bool? screenCapable}) async {
    accepted.add((id, screenCapable));

    if (_failure case final failure?) throw failure;

    return _rows
        .firstWhere((game) => game.id == id)
        .copyWith(status: .accepted);
  }

  /// The table a held grant belongs to still waits for its opponent.
  @override
  Future<Game> getGameById(String id) async =>
      Game.defaults().copyWith(id: id, status: .waiting);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _Harness {
  _Harness(this.container, this.router, this.devices, this.repository);

  final ProviderContainer container;
  final GoRouter router;
  final FakeCaptureDevices devices;
  final _Repository repository;

  CaptureGrant? get grant => container.read(captureGrantProvider);

  String get location => router.routerDelegate.currentConfiguration.uri.path;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  bool isSignedIn = true,
  FakeCaptureDevices? devices,
  Object? failure,
}) async {
  tester.view.physicalSize = const Size(1100, 1600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final updates = StreamController<Game>.broadcast();

  addTearDown(updates.close);

  final capture = devices ?? FakeCaptureDevices();
  final repository = _Repository(failure: failure);
  final rows = _page(_rows);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SingleChildScrollView(
            child: LobbyBoard(balance: 0, onAddFunds: (_) {}),
          ),
        ),
      ),
      GoRoute(
        path: '/signin',
        builder: (_, _) => const Scaffold(body: Text('sign-in')),
      ),
      GoRoute(
        path: '/:id',
        builder: (_, state) =>
            Scaffold(body: Text('the board of ${state.pathParameters['id']}')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        lobbyRepositoryProvider.overrideWith((ref) => repository),
        // The header's live strip asks for the players counts; the real
        // provider goes to the network and re-arms a timer (EG-802).
        playersStatsProvider.overrideWith(
          (ref) async => const PlayersStats(total: 0, online: 0),
        ),
        lobbyProvider.overrideWith((ref) => Stream.value(rows)),
        lobbyUpdatesProvider.overrideWith((ref) => updates.stream),
        sessionAccessTokenProvider.overrideWithValue(
          isSignedIn ? 'a.real.token' : null,
        ),
        currentUserProvider.overrideWith(
          (ref) async =>
              isSignedIn ? const User(id: 7, nickname: 'winged004') : null,
        ),
        captureDevicesRepositoryProvider.overrideWithValue(capture),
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

  await tester.pump(const Duration(milliseconds: 100));

  final container = ProviderScope.containerOf(
    tester.element(find.byType(LobbyBoard)),
  );

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  return _Harness(container, router, capture, repository);
}

/// The Join button on [creator]'s row.
Finder _join(String creator) => find.byKey(E2eKeys.lobbyJoin(creator));

/// Presses Join on [creator]'s row, then lets the grant, the accept and the
/// snack's slide-in settle.
Future<void> _pressJoin(WidgetTester tester, String creator) async {
  await tester.ensureVisible(_join(creator));
  await tester.pump();

  await tester.tap(_join(creator));
  await tester.pump();

  // A Rec row says what is recorded first (EG-730); going through with it is
  // the press the browser's prompts follow.
  final confirm = find.byKey(E2eKeys.lobbyRecordedJoinConfirm);

  if (confirm.evaluate().isNotEmpty) {
    await tester.tap(confirm);
    await tester.pump();
  }

  await tester.pump(const Duration(milliseconds: 750));
}

/// The sentence a refusal of [sources] is said in.
String _requires(String sources) {
  final capture = t.recording.capture;

  return '${capture.requires(sources: sources)} ${capture.howToAllow}';
}

void main() {
  final capture = t.recording.capture;

  testWidgets('Join on a Rec row asks first and declares the screen', (
    tester,
  ) async {
    final app = await _pump(tester);

    await _pressJoin(tester, 'player0');

    expect(app.devices.asked, const <CaptureSource>[
      .screen,
      .camera,
      .microphone,
    ]);

    expect(app.repository.accepted, [('g0', true)]);
    expect(app.location, '/g0');
    expect(app.grant?.seat, const CaptureSeat.seated('g0'));
  });

  testWidgets('Join on a Rec row says what is recorded before the browser is '
      'asked for anything', (tester) async {
    // The browser's prompt used to be the first the player heard of it, with
    // the create form beside the row saying Fair-play: Off (EG-730).
    final app = await _pump(tester);

    await tester.ensureVisible(_join('player0'));
    await tester.pump();
    await tester.tap(_join('player0'));
    await tester.pump();

    expect(find.text(t.lobby.recordedJoin.title), findsOneWidget);
    expect(find.text(t.lobby.recordedJoin.body), findsOneWidget);
    expect(app.devices.asked, isEmpty);
    expect(app.repository.accepted, isEmpty);
  });

  testWidgets('declining that leaves the row, asks for nothing and seats '
      'nobody', (tester) async {
    final app = await _pump(tester);

    await tester.ensureVisible(_join('player0'));
    await tester.pump();
    await tester.tap(_join('player0'));
    await tester.pump();
    await tester.tap(find.byKey(E2eKeys.lobbyRecordedJoinCancel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));

    expect(find.text(t.lobby.recordedJoin.title), findsNothing);
    expect(app.devices.asked, isEmpty);
    expect(app.repository.accepted, isEmpty);
    expect(app.location, '/');

    // The row can be pressed again: declining is not a held Join.
    await _pressJoin(tester, 'player0');

    expect(app.repository.accepted, [('g0', true)]);
  });

  testWidgets('Join on an Off row asks for nothing', (tester) async {
    final app = await _pump(tester);

    await _pressJoin(tester, 'player1');

    expect(find.text(t.lobby.recordedJoin.title), findsNothing);
    expect(app.devices.asked, isEmpty);
    expect(app.repository.accepted, [('g1', null)]);
    expect(app.location, '/g1');
    expect(app.grant, isNull);
  });

  testWidgets('a refused source makes no call and leaves the row', (
    tester,
  ) async {
    final app = await _pump(
      tester,
      devices: FakeCaptureDevices(isCameraGranted: false),
    );

    await _pressJoin(tester, 'player0');

    expect(app.repository.accepted, isEmpty);
    expect(find.text(_requires(capture.sourceCamera)), findsOneWidget);
    expect(app.location, '/');
    expect(_join('player0'), findsOneWidget);
    expect(app.grant, isNull);
  });

  testWidgets(
    'GR-PRES-18: a second recorded seat is refused in its own words and nothing is seated',
    (tester) async {
      final app = await _pump(tester, failure: fullTableHeldError());

      await _pressJoin(tester, 'player0');

      expect(app.repository.accepted, [('g0', true)]);
      expect(find.text(capture.fullTableHeld), findsOneWidget);
      expect(find.text(t.lobby.board.joinError), findsNothing);
      expect(app.location, '/');

      // The grant asked in the click had no seat to go to.
      expect(app.devices.opened, hasLength(3));
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
      expect(app.grant, isNull);
    },
  );

  testWidgets(
    'while a Full table is held, Join on another Rec row is refused before any prompt or call',
    (tester) async {
      final app = await _pump(tester);
      final grants = app.container.read(captureGrantProvider.notifier);

      await grants.request();
      grants.holdFor(const .waiting('mine'));
      await tester.pump();

      final held = app.grant;
      final asked = app.devices.asked.length;

      await _pressJoin(tester, 'player0');

      expect(app.devices.asked, hasLength(asked));
      expect(app.repository.accepted, isEmpty);
      expect(find.text(capture.fullTableHeld), findsOneWidget);
      expect(app.location, '/');

      // The table the player holds keeps its screen.
      expect(app.grant, held);
      expect(app.grant?.seat, const CaptureSeat.waiting('mine'));
      expect(app.devices.isStopped(held!.screen!), isFalse);
    },
  );

  testWidgets(
    'a guest pressing Join on a Rec row goes to sign-in without a prompt',
    (tester) async {
      final app = await _pump(tester, isSignedIn: false);

      await _pressJoin(tester, 'player0');

      expect(app.location, '/signin');
      expect(app.devices.asked, isEmpty);
      expect(app.repository.accepted, isEmpty);
    },
  );

  testWidgets(
    'a second Join while the picker is open asks once and accepts once',
    (tester) async {
      final gate = Completer<void>();
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(screenGate: gate),
      );

      await tester.ensureVisible(_join('player0'));
      await tester.pump();

      await tester.tap(_join('player0'));
      await tester.pump();
      await tester.tap(find.byKey(E2eKeys.lobbyRecordedJoinConfirm));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(_join('player0'));
      await tester.pump();

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.devices.asked, hasLength(3));
      expect(app.repository.accepted, [('g0', true)]);
      expect(app.location, '/g0');

      // The player's own double press is not a second table.
      expect(find.text(capture.fullTableHeld), findsNothing);
    },
  );
}
