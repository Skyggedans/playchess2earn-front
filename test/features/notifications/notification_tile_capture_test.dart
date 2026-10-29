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

Game _game({required bool isRecordable}) => Game.defaults().copyWith(
  id: 'g3',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  type: .challenge,
  recordable: isRecordable,
);

Notification _invite({bool isRecordable = true}) => Notification(
  id: 7,
  type: .inviteToGame,
  createdAt: DateTime(2026, 10, 29, 14, 30),
  fromUser: _sender,
  lobbyGame: _game(isRecordable: isRecordable),
);

/// The bell's own feed: one page holding [_page], and every accept made
/// through `/notification/{id}/accept`.
class _Notifications implements NotificationsRepository {
  _Notifications(this._page);

  final List<Notification> _page;

  final accepted = <int>[];

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => (page == 0 ? _page : <Notification>[]).lock;

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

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

Future<_Harness> _pump(
  WidgetTester tester, {
  required _Lobby lobby,
  Notification? invite,
  FakeCaptureDevices? devices,
}) async {
  await tester.binding.setSurfaceSize(const Size(500, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final capture = devices ?? FakeCaptureDevices();
  final notifications = _Notifications([invite ?? _invite()]);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: SingleChildScrollView(child: NotificationsList()),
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
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(NotificationsList)),
  );

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  return _Harness(container, router, capture, notifications);
}

/// The invite's Accept.
Finder get _accept => find.text(t.common.accept);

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
