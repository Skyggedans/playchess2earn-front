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
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_rail.dart';

import '../../support/fake_capture.dart';

/// Accepting a recorded challenge from the profile's "Upcoming challenges"
/// card seats the player at a recorded table, so the Accept asks for the
/// screen, the camera and the microphone in its own click before the accept
/// and declares the screen. A refusal accepts nothing and leaves the
/// challenge on the card.
final _challenge = Game.defaults().copyWith(
  id: 'c1',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  type: .challenge,
  creatorNickname: 'alice',
  timeLimit: .limited,
  time: const Duration(minutes: 3),
  timeIncrement: const Duration(seconds: 2),
  recordable: true,
);

/// The pending challenge, and every accept with the screen it declared. A
/// [_failure] is persistent: every accept throws it.
class _Lobby implements LobbyRepository {
  _Lobby({this._failure});

  final Object? _failure;

  final accepted = <(String, bool?)>[];

  @override
  Future<List<Game>> getIncomingChallenges() async =>
      accepted.isEmpty || _failure != null ? [_challenge] : [];

  @override
  Future<Game> acceptGame(String id, {bool? screenCapable}) async {
    accepted.add((id, screenCapable));

    if (_failure case final failure?) throw failure;

    return _challenge.copyWith(status: .accepted);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// The bell, which an accepted challenge is dismissed from: empty and quiet.
class _Notifications implements NotificationsRepository {
  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => const IListConst([]);

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

  @override
  Future<int> fetchUnreadCount() async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _Harness {
  _Harness(this.container, this.router, this.devices, this.lobby);

  final ProviderContainer container;
  final GoRouter router;
  final FakeCaptureDevices devices;
  final _Lobby lobby;

  CaptureGrant? get grant => container.read(captureGrantProvider);

  String get location => router.routerDelegate.currentConfiguration.uri.path;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  FakeCaptureDevices? devices,
  Object? failure,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final capture = devices ?? FakeCaptureDevices();
  final lobby = _Lobby(failure: failure);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Center(child: SizedBox(width: 640, child: ChallengesCard())),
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
        authorizedDioProvider.overrideWith((ref) => Dio()),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'bob'),
        ),
        lobbyRepositoryProvider.overrideWith((ref) => lobby),
        notificationsRepositoryProvider.overrideWith((ref) => _Notifications()),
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
    tester.element(find.byType(ChallengesCard)),
  );

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  return _Harness(container, router, capture, lobby);
}

/// The challenge's Accept.
Finder get _accept => find.text(t.user.profile.actions.accept);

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
    'accepting a recorded challenge from the profile asks first and declares the screen',
    (tester) async {
      final app = await _pump(tester);

      await _pressAccept(tester);

      expect(app.devices.asked, const <CaptureSource>[
        .screen,
        .camera,
        .microphone,
      ]);

      expect(app.lobby.accepted, [('c1', true)]);
      expect(app.location, '/c1');
      expect(app.grant?.seat, const CaptureSeat.seated('c1'));
    },
  );

  testWidgets(
    'a second Accept while the picker is open asks once and accepts once',
    (tester) async {
      final gate = Completer<void>();
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(screenGate: gate),
      );

      await tester.tap(_accept);
      await tester.pump();

      await tester.tap(_accept);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      // The player's own double press is not a second table.
      expect(find.text(capture.fullTableHeld), findsNothing);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.devices.asked, hasLength(3));
      expect(app.lobby.accepted, [('c1', true)]);
      expect(app.location, '/c1');
      expect(find.text(capture.fullTableHeld), findsNothing);
    },
  );

  testWidgets(
    'a refused source keeps the challenge on the profile and accepts nothing',
    (tester) async {
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(isCameraGranted: false),
      );

      await _pressAccept(tester);

      expect(app.lobby.accepted, isEmpty);
      expect(find.text(_requires(capture.sourceCamera)), findsOneWidget);
      expect(_accept, findsOneWidget);
      expect(app.location, '/');
      expect(app.grant, isNull);
    },
  );

  testWidgets(
    'a recorded challenge refused as a second table says so in its own words',
    (tester) async {
      final app = await _pump(tester, failure: fullTableHeldError());

      await _pressAccept(tester);

      expect(app.lobby.accepted, [('c1', true)]);
      expect(find.text(capture.fullTableHeld), findsOneWidget);
      expect(
        find.text(t.user.profile.overview.challengeUnavailable),
        findsNothing,
      );

      expect(app.location, '/');
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
      expect(app.grant, isNull);
    },
  );

  testWidgets(
    'a recorded challenge withdrawn in the meantime says it is no longer available and opens nothing',
    (tester) async {
      final app = await _pump(tester, failure: challengeWithdrawnError());

      await _pressAccept(tester);

      expect(app.lobby.accepted, [('c1', true)]);
      expect(
        find.text(t.user.profile.overview.challengeUnavailable),
        findsOneWidget,
      );

      expect(find.text(capture.fullTableHeld), findsNothing);
      expect(app.location, '/');

      // The grant asked in the click had no seat to go to.
      expect(app.devices.opened, hasLength(3));
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
      expect(app.grant, isNull);
    },
  );
}
