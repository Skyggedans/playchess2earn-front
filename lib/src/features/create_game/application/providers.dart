import 'package:playchess2earn/src/features/create_game/domain/usecases/create_public_game_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/integration/lobby_adapter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Binds the use case's persistence port to the lobby's integration adapter
/// (game creation is a lobby operation — the created game enters its waiting
/// list).
@riverpod
CreatePublicGameUseCase createPublicGameUseCase(Ref ref) {
  return CreatePublicGameUseCase(
    createGame: (game) => createLobbyGame(ref, game),
  );
}

/// Presentation-facing facade over [CreatePublicGameUseCase].
@riverpod
class CreateGameController extends _$CreateGameController {
  @override
  void build() {}

  /// Creates a public game from [game] and returns the created entity.
  Future<Game> create(Game game) {
    return ref.read(createPublicGameUseCaseProvider)(game);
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
