import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

/// A recorded challenge accepted from the bell seats the player through the
/// capture grant, which holds the camera, the microphone and the screen for
/// the game once the accept returns. So the accept must reach the server even
/// when the bell has no list to take the invite out of by the time the browser
/// answers — or the grant is held for a game the player was never seated at.
const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

final _game = Game.defaults().copyWith(
  id: 'g3',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  type: .challenge,
  recordable: true,
);

final _invite = Notification(
  id: 7,
  type: .inviteToGame,
  createdAt: DateTime(2026, 10, 29, 14, 30),
  lobbyGame: _game,
);

/// The bell's controller before its first page has come in: no list at all.
class _Unloaded extends NotificationsController {
  @override
  Stream<IList<Notification>> build() {
    final pages = StreamController<IList<Notification>>();

    ref.onDispose(pages.close);

    return pages.stream;
  }
}

/// The lobby's accept, recorded with the screen it declared. A [_failure] is
/// persistent.
class _Lobby implements LobbyRepository {
  _Lobby({this._failure});

  final Object? _failure;

  /// Every accept the server got, with its `screenCapable`.
  final accepted = <(String, bool?)>[];

  @override
  Future<Game> acceptGame(String id, {bool? screenCapable}) async {
    accepted.add((id, screenCapable));

    if (_failure case final failure?) throw failure;

    return _game.copyWith(status: .accepted);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

ProviderContainer _container(_Lobby lobby, FakeCaptureDevices devices) {
  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
      notificationsControllerProvider.overrideWith(_Unloaded.new),
      lobbyRepositoryProvider.overrideWith((ref) => lobby),
      captureDevicesRepositoryProvider.overrideWithValue(devices),
    ],
  );

  addTearDown(container.dispose);

  // Listened for the whole test, as bootstrap keeps them in the app.
  container
    ..listen(captureGrantProvider, (_, _) {})
    ..listen(notificationsControllerProvider, (_, _) {});

  return container;
}

/// Seats the player at the invite's game, as the bell's Accept does.
Future<CaptureSeating<void>> _seat(ProviderContainer container) => container
    .read(captureGrantProvider.notifier)
    .seat(
      isRecordable: true,
      call: (screenCapable) => container
          .read(notificationsControllerProvider.notifier)
          .acceptRecordedChallenge(_invite, screenCapable: screenCapable),
      seatOf: (_) => const .seated('g3'),
    );

void main() {
  test(
    'a recorded challenge accepted while the bell has no list is still accepted through the lobby, so the grant is held for a seat the server took',
    () async {
      final lobby = _Lobby();
      final container = _container(lobby, FakeCaptureDevices());

      expect(container.read(notificationsControllerProvider).value, isNull);

      final seating = await _seat(container);

      expect(seating, isA<CaptureSeated<void>>());
      expect(lobby.accepted, [('g3', true)]);
      expect(
        container.read(captureGrantProvider)?.seat,
        const CaptureSeat.seated('g3'),
      );
    },
  );

  test(
    'a recorded challenge refused while the bell has no list is rethrown, so the grant asked for it is let go',
    () async {
      final lobby = _Lobby(failure: challengeWithdrawnError());
      final devices = FakeCaptureDevices();
      final container = _container(lobby, devices);

      expect(container.read(notificationsControllerProvider).value, isNull);

      await expectLater(_seat(container), throwsA(isA<DioException>()));

      expect(lobby.accepted, [('g3', true)]);
      expect(devices.opened, hasLength(3));
      expect(devices.opened.values.every(devices.isStopped), isTrue);
      expect(container.read(captureGrantProvider), isNull);
    },
  );
}
