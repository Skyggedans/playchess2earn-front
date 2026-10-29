import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

const _me = User(id: 7, nickname: 'creator');

/// The lobby as far as cancelling a waiting table reaches it. Every cancel is
/// held until [answer] completes, the way a real one is out for a few frames.
class _Lobby implements LobbyRepository {
  _Lobby({this.isCancelRefused = false});

  /// The server refuses every cancel, as it does once the game has started.
  final bool isCancelRefused;

  final Completer<void> answer = Completer<void>();
  final List<String> cancelled = [];

  @override
  Future<void> cancelGame(String id) async {
    cancelled.add(id);

    await answer.future;

    if (isCancelRefused) throw Exception('the game has already started');
  }

  @override
  Future<Game> getGameById(String id) async =>
      Game.defaults().copyWith(id: id, status: .waiting);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

class _App {
  _App(this.lobby) {
    container = ProviderContainer(
      overrides: [
        captureDevicesRepositoryProvider.overrideWithValue(devices),
        lobbyRepositoryProvider.overrideWith((ref) => lobby),
        currentUserProvider.overrideWith((ref) async => _me),
      ],
    );

    addTearDown(container.dispose);

    // Listened for the whole test, as bootstrap keeps it in the app.
    container.listen(captureGrantProvider, (_, _) {});
  }

  final _Lobby lobby;
  final FakeCaptureDevices devices = FakeCaptureDevices();

  late final ProviderContainer container;

  CaptureGrant? get grant => container.read(captureGrantProvider);

  /// The creator's click: a grant asked for, then held for the table it made.
  Future<void> holdFor(String gameId) async {
    await container.read(currentUserProvider.future);

    final grants = container.read(captureGrantProvider.notifier);

    await grants.request();
    grants.holdFor(.waiting(gameId));
  }

  /// The Cancel button, through the game controller's own read of the use
  /// case: read, not watched, so nothing keeps the use case up while the
  /// cancel is out, and the frames it takes pass before the server answers.
  Future<void> cancel(String gameId) async {
    final cancelling = container.read(cancelWaitingGameUseCaseProvider)(gameId);

    await pumpEventQueue();
    lobby.answer.complete();

    await cancelling;
  }
}

void main() {
  test('cancelling your own waiting table lets its grant go', () async {
    final app = _App(_Lobby());

    await app.holdFor('g1');

    final screen = app.grant!.screen!;

    await app.cancel('g1');

    expect(app.lobby.cancelled, ['g1']);
    expect(app.devices.isStopped(screen), isTrue);
    expect(app.grant, isNull);
  });

  test(
    'a cancel the server refuses keeps the grant for the game that started',
    () async {
      final app = _App(_Lobby(isCancelRefused: true));

      await app.holdFor('g1');

      final screen = app.grant!.screen!;

      await expectLater(app.cancel('g1'), throwsException);

      expect(app.devices.isStopped(screen), isFalse);
      expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
    },
  );

  test('cancelling another table keeps the grant held for this one', () async {
    final app = _App(_Lobby());

    await app.holdFor('g1');

    final screen = app.grant!.screen!;

    await app.cancel('g9');

    expect(app.devices.isStopped(screen), isFalse);
    expect(app.grant?.seat, const CaptureSeat.waiting('g1'));
  });
}
