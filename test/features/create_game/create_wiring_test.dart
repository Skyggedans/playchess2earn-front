import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

/// A lobby whose create takes a real round trip, as the network's does.
class _SlowLobby implements LobbyRepository {
  @override
  Future<Game> createGame(Game game, {bool? screenCapable}) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));

    return game.copyWith(id: 'g7', position: 1);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// The create path as the app wires it, with nothing overridden but the
/// repository (EG-722). The form's own tests replace the use-case provider, so
/// they never ran the adapter that refetches the lobby after the request — and
/// that adapter was handed the Ref of a provider nothing listens to, which is
/// disposed before any real request returns. The server had created the game
/// and the form said it could not.
void main() {
  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [lobbyRepositoryProvider.overrideWithValue(_SlowLobby())],
    );

    addTearDown(container.dispose);

    return container;
  }

  test('a game the server created is returned to the form', () async {
    final scope = container();

    final created = await scope
        .read(createGameControllerProvider.notifier)
        .create(Game.defaults());

    expect(created.id, 'g7');
  });

  test('and the lobby is told to refetch its whole-list reads', () async {
    final scope = container();
    final revision = scope.listen(lobbyListRevisionProvider, (_, _) {});
    final before = revision.read();

    await scope
        .read(createGameControllerProvider.notifier)
        .create(Game.defaults());

    expect(revision.read(), isNot(before));
  });

  test('a challenge the server created is returned too', () async {
    final scope = container();

    final created = await scope
        .read(createGameControllerProvider.notifier)
        .createChallenge(Game.defaults(), nickname: 'anna');

    expect(created.id, 'g7');
  });
}
