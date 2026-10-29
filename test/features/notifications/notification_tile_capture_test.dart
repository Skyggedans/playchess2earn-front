import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_button.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_card.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_list.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

/// Accepting a recorded challenge from the bell seats the player at a recorded
/// table, so the Accept asks for the screen, the camera and the microphone in
/// its own click — the screen picker needs the click's user activation —
/// before the accept, and accepts through the lobby, whose accept takes the
/// screen declaration. A refusal accepts nothing and leaves the invite.
const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');
const _sender = User(
  id: 2,
  email: 'alice@test',
  nickname: 'alice',
  rating: 1600,
);

const _otherSender = User(
  id: 3,
  email: 'carol@test',
  nickname: 'carol',
  rating: 1550,
);

Game _game({required bool isRecordable, String id = 'g3'}) =>
    Game.defaults().copyWith(
      id: id,
      bet: Money.fromNum(10, isoCode: 'USDT'),
      type: .challenge,
      recordable: isRecordable,
    );

Notification _invite({
  bool isRecordable = true,
  int id = 7,
  String gameId = 'g3',
  User sender = _sender,
  DateTime? createdAt,
}) => Notification(
  id: id,
  type: .inviteToGame,
  createdAt: createdAt ?? DateTime(2026, 10, 29, 14, 30),
  fromUser: sender,
  lobbyGame: _game(isRecordable: isRecordable, id: gameId),
);

/// A credited deposit: a tile of another kind than an invite's, with no
/// footer.
Notification _deposit({required DateTime createdAt}) => Notification(
  id: 9,
  type: .depositCredited,
  createdAt: createdAt,
  message: '+10 USDT',
);

/// [minute] minutes past midnight today, by the reader's calendar: the bell's
/// Today.
DateTime _today({int minute = 0}) {
  final now = DateTime.now();

  return DateTime(now.year, now.month, now.day, 0, minute);
}

/// Noon yesterday, by the reader's calendar: the bell's Earlier.
DateTime _yesterday() {
  final now = DateTime.now();

  return DateTime(now.year, now.month, now.day - 1, 12);
}

/// The bell's own feed: one page holding [_page], what the STOMP topic pushes
/// after it, and every accept made through `/notification/{id}/accept`.
class _Notifications implements NotificationsRepository {
  _Notifications(this._page);

  final List<Notification> _page;

  final _pushed = StreamController<IList<Notification>>.broadcast();

  final accepted = <int>[];

  /// [notification] arrives over STOMP.
  void arrive(Notification notification) => _pushed.add([notification].lock);

  Future<void> close() => _pushed.close();

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => (page == 0 ? _page : <Notification>[]).lock;

  @override
  Stream<IList<Notification>> watchForUser(int userId) => _pushed.stream;

  @override
  Future<void> accept(Notification notification) async {
    accepted.add(notification.id);
  }

  @override
  Future<int> fetchUnreadCount() async => _page.length;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// The lobby's accept, recorded with the screen it declared.
///
/// Like the real repository, whose requests ride its data source's cancel
/// token, an accept still out when the provider is disposed is cancelled. A
/// [_gate] holds every accept until the test completes it, the way a real
/// request lets frames pass; a [_failure] is persistent.
class _Lobby implements LobbyRepository {
  _Lobby({this._gate, this._failure});

  final Completer<void>? _gate;
  final Object? _failure;

  /// Every accept the server got, with its `screenCapable`.
  final accepted = <(String, bool?)>[];

  int _disposals = 0;

  void dispose() => _disposals++;

  @override
  Future<Game> acceptGame(String id, {bool? screenCapable}) async {
    accepted.add((id, screenCapable));

    final disposals = _disposals;

    await _gate?.future;

    if (_disposals != disposals) {
      throw DioException(
        requestOptions: RequestOptions(path: '/lobby/$id/accept'),
        type: .cancel,
      );
    }

    if (_failure case final failure?) throw failure;

    return _game(isRecordable: true).copyWith(status: .accepted);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _Harness {
  _Harness(this.container, this.router, this.devices, this.notifications);

  final ProviderContainer container;
  final GoRouter router;
  final FakeCaptureDevices devices;
  final _Notifications notifications;

  CaptureGrant? get grant => container.read(captureGrantProvider);

  String get location => router.routerDelegate.currentConfiguration.uri.path;
}

/// Pumps the feed on its own page, or, [isInBell], behind the header bell on
/// a desktop window, where it is drawn in the dropdown.
Future<_Harness> _pump(
  WidgetTester tester, {
  required _Lobby lobby,
  Notification? invite,
  FakeCaptureDevices? devices,
  bool isInBell = false,
}) async {
  if (isInBell) {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  } else {
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  final capture = devices ?? FakeCaptureDevices();
  final notifications = _Notifications([invite ?? _invite()]);

  addTearDown(notifications.close);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: isInBell
              ? const Align(alignment: .topRight, child: NotificationsButton())
              : const SingleChildScrollView(child: NotificationsList()),
        ),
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
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        notificationsRepositoryProvider.overrideWith((ref) => notifications),
        lobbyRepositoryProvider.overrideWith((ref) {
          ref.onDispose(lobby.dispose);

          return lobby;
        }),
        captureDevicesRepositoryProvider.overrideWithValue(capture),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
          // The dropdown's card is a fixed 404px, and the invite's Accept and
          // Decline name no font family, so the test draws them in the
          // placeholder face, about twice as wide as the product's: scaled
          // back to the product's width, the footer fits as it does there.
          builder: isInBell
              ? (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(0.6)),
                  child: child!,
                )
              : null,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  final container = ProviderScope.containerOf(
    tester.element(
      find.byType(isInBell ? NotificationsButton : NotificationsList),
    ),
  );

  // Listened for the whole test, as bootstrap keeps them in the app.
  container
    ..listen(captureGrantProvider, (_, _) {})
    ..listen(notificationsControllerProvider, (_, _) {});

  return _Harness(container, router, capture, notifications);
}

/// The invite's Accept.
Finder get _accept => find.text(t.common.accept);

/// The Accept on the tile of the notification [id].
Finder _acceptOn(int id) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is NotificationTile && widget.notification.id == id,
  ),
  matching: _accept,
);

/// What the bell says when an accept was refused.
String get _acceptError => t.notifications.notificationTile.acceptError;

/// Opens the header bell's dropdown.
Future<void> _openBell(WidgetTester tester) async {
  await tester.tap(find.byType(NotificationsButton));
  await tester.pumpAndSettle();

  expect(find.byType(NotificationsCard), findsOneWidget);
}

/// Clicks outside the dropdown, whose barrier closes it.
Future<void> _closeBell(WidgetTester tester) async {
  await tester.tapAt(const Offset(20, 880));
  await tester.pumpAndSettle();

  expect(find.byType(NotificationsCard), findsNothing);
}

/// Presses Accept, then lets the grant, the accept and the snack's slide-in
/// settle.
Future<void> _pressAccept(WidgetTester tester) async {
  await tester.tap(_accept);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

/// The sentence a refusal of [sources] is said in.
String _requires(String sources) {
  final capture = t.recording.capture;

  return '${capture.requires(sources: sources)} ${capture.howToAllow}';
}

void main() {
  final capture = t.recording.capture;

  testWidgets(
    'accepting a recorded invite asks first, accepts through the lobby with the screen declared and opens the board',
    (tester) async {
      final lobby = _Lobby();
      final app = await _pump(tester, lobby: lobby);

      await _pressAccept(tester);

      expect(app.devices.asked, const <CaptureSource>[
        .screen,
        .camera,
        .microphone,
      ]);

      expect(lobby.accepted, [('g3', true)]);
      expect(app.notifications.accepted, isEmpty);
      expect(app.location, '/g3');
      expect(app.grant?.seat, const CaptureSeat.seated('g3'));
    },
  );

  testWidgets(
    'the board opens even though the accepted tile left the bell mid-request',
    (tester) async {
      final gate = Completer<void>();
      final lobby = _Lobby(gate: gate);
      final app = await _pump(tester, lobby: lobby);

      await tester.tap(_accept);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      // The tile is taken out of the bell the moment the accept goes out.
      expect(lobby.accepted, [('g3', true)]);
      expect(_accept, findsNothing);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.location, '/g3');
      expect(app.grant?.seat, const CaptureSeat.seated('g3'));
    },
  );

  testWidgets(
    'a second Accept while the picker is open asks once and accepts once',
    (tester) async {
      final gate = Completer<void>();
      final lobby = _Lobby();
      final app = await _pump(
        tester,
        lobby: lobby,
        devices: FakeCaptureDevices(screenGate: gate),
      );

      await tester.tap(_accept);
      await tester.pump();

      await tester.tap(_accept);
      await tester.pump();

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.devices.asked, hasLength(3));
      expect(lobby.accepted, [('g3', true)]);
      expect(app.location, '/g3');

      // The player's own double press is not a second table.
      expect(find.text(capture.fullTableHeld), findsNothing);
    },
  );

  testWidgets(
    'a notification arriving while the picker is open leaves the busy Accept with its own invite',
    (tester) async {
      final gate = Completer<void>();
      final lobby = _Lobby();
      final app = await _pump(
        tester,
        lobby: lobby,
        invite: _invite(createdAt: _today()),
        devices: FakeCaptureDevices(screenGate: gate),
      );

      await tester.tap(_acceptOn(7));
      await tester.pump();

      // Another invite lands above it in Today while the picker is open.
      app.notifications.arrive(
        _invite(
          id: 8,
          gameId: 'g4',
          sender: _otherSender,
          createdAt: _today(minute: 1),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(_accept, findsNWidgets(2));

      await tester.tap(_acceptOn(7));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      // The player's own second press is not a second table.
      expect(find.text(capture.fullTableHeld), findsNothing);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.devices.asked, hasLength(3));
      expect(lobby.accepted, [('g3', true)]);
      expect(app.location, '/g3');
      expect(find.text(capture.fullTableHeld), findsNothing);
    },
  );

  testWidgets(
    'an invite from yesterday keeps its busy Accept and is still accepted when a notification arrives today while the picker is open',
    (tester) async {
      final gate = Completer<void>();
      final lobby = _Lobby();
      final app = await _pump(
        tester,
        lobby: lobby,
        invite: _invite(createdAt: _yesterday()),
        devices: FakeCaptureDevices(screenGate: gate),
      );

      await tester.tap(_accept);
      await tester.pump();

      // A Today group opens above Earlier, where the invite is.
      app.notifications.arrive(_deposit(createdAt: _today()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      await tester.tap(_acceptOn(7));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      // The player's own second press is not a second table.
      expect(find.text(capture.fullTableHeld), findsNothing);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.devices.asked, hasLength(3));
      expect(lobby.accepted, [('g3', true)]);
      expect(find.text(_acceptError), findsNothing);
      expect(app.location, '/g3');
      expect(app.grant?.seat, const CaptureSeat.seated('g3'));
    },
  );

  testWidgets(
    'an invite is still accepted once everything is granted though the bell closed while the browser asked',
    (tester) async {
      final gate = Completer<void>();
      final lobby = _Lobby();
      final app = await _pump(
        tester,
        lobby: lobby,
        devices: FakeCaptureDevices(screenGate: gate),
        isInBell: true,
      );

      await _openBell(tester);

      await tester.tap(_accept);
      await tester.pump();

      await _closeBell(tester);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(lobby.accepted, [('g3', true)]);
      expect(find.text(_acceptError), findsNothing);
      expect(app.location, '/g3');
      expect(app.grant?.seat, const CaptureSeat.seated('g3'));
    },
  );

  testWidgets(
    'a bell closed while the accept is in flight opens the board without calling the accept refused',
    (tester) async {
      final gate = Completer<void>();
      final lobby = _Lobby(gate: gate);
      final app = await _pump(tester, lobby: lobby, isInBell: true);

      await _openBell(tester);

      await tester.tap(_accept);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      // The tile has left the bell with the accept out.
      expect(lobby.accepted, [('g3', true)]);
      expect(_accept, findsNothing);

      await _closeBell(tester);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.text(_acceptError), findsNothing);
      expect(app.location, '/g3');
      expect(app.grant?.seat, const CaptureSeat.seated('g3'));
    },
  );

  testWidgets(
    'a refused source keeps the invite in the bell and accepts nothing',
    (tester) async {
      final lobby = _Lobby();
      final app = await _pump(
        tester,
        lobby: lobby,
        devices: FakeCaptureDevices(isCameraGranted: false),
      );

      await _pressAccept(tester);

      expect(lobby.accepted, isEmpty);
      expect(app.notifications.accepted, isEmpty);
      expect(find.text(_requires(capture.sourceCamera)), findsOneWidget);
      expect(_accept, findsOneWidget);
      expect(app.location, '/');
      expect(app.grant, isNull);
    },
  );

  testWidgets(
    'a recorded accept refused as a second table says so in its own words, puts the invite back and opens nothing',
    (tester) async {
      final gate = Completer<void>();
      final lobby = _Lobby(gate: gate, failure: fullTableHeldError());
      final app = await _pump(tester, lobby: lobby);

      await tester.tap(_accept);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(_accept, findsNothing);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.text(capture.fullTableHeld), findsOneWidget);
      expect(_accept, findsOneWidget);
      expect(app.location, '/');

      // The grant asked in the click had no seat to go to.
      expect(app.devices.opened, hasLength(3));
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
      expect(app.grant, isNull);
    },
  );

  testWidgets(
    'a recorded accept of a challenge withdrawn in the meantime says it could not accept, puts the invite back and opens nothing',
    (tester) async {
      final lobby = _Lobby(failure: challengeWithdrawnError());
      final app = await _pump(tester, lobby: lobby);

      await _pressAccept(tester);

      expect(lobby.accepted, [('g3', true)]);
      expect(find.text(_acceptError), findsOneWidget);
      expect(find.text(capture.fullTableHeld), findsNothing);
      expect(_accept, findsOneWidget);
      expect(app.location, '/');

      // The grant asked in the click had no seat to go to.
      expect(app.devices.opened, hasLength(3));
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
      expect(app.grant, isNull);
    },
  );

  testWidgets('an unrecorded invite is accepted as before', (tester) async {
    final lobby = _Lobby();
    final app = await _pump(
      tester,
      lobby: lobby,
      invite: _invite(isRecordable: false),
    );

    await _pressAccept(tester);

    expect(app.notifications.accepted, [7]);
    expect(app.devices.asked, isEmpty);
    expect(lobby.accepted, isEmpty);
    expect(app.grant, isNull);
  });
}
