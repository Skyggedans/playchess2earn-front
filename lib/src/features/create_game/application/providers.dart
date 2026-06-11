import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/integration/lobby_adapter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Submits the finished draft. Game creation is a lobby operation (the created
/// game enters the lobby's waiting list), reached through the lobby's
/// integration adapter.
@riverpod
class CreateGameController extends _$CreateGameController {
  @override
  void build() {}

  /// Creates a public game from [game] and returns the created entity.
  Future<Game> create(Game game) async {
    return await createLobbyGame(ref, game.copyWith(type: .public));
  }
}

/// The in-progress [Game] the create-game form edits before submission. Kept
/// alive so the draft survives navigation and rebuilds.
@Riverpod(keepAlive: true)
class NewGameDraft extends _$NewGameDraft {
  @override
  Game build() => Game.smartDefaults();

  void update(Game game) {
    state = game;
  }

  void reset() {
    state = Game.smartDefaults();
  }
}
