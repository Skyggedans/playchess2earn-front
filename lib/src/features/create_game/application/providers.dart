import 'package:playchess2earn/src/features/create_game/domain/usecases/create_challenge_game_use_case.dart';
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

/// Binds the challenge use case to the same lobby persistence port; the
/// backend routes a challenge-typed game to the challenged player instead of
/// the public lobby.
@riverpod
CreateChallengeGameUseCase createChallengeGameUseCase(Ref ref) {
  return CreateChallengeGameUseCase(
    createGame: (game) => createLobbyGame(ref, game),
  );
}

/// Presentation-facing facade over the create-game use cases.
@riverpod
class CreateGameController extends _$CreateGameController {
  @override
  void build() {}

  /// Creates a public game from [game] and returns the created entity.
  Future<Game> create(Game game) {
    return ref.read(createPublicGameUseCaseProvider)(game);
  }

  /// Creates a challenge to [nickname] from [game] and returns the created
  /// entity.
  Future<Game> createChallenge(Game game, {required String nickname}) {
    return ref.read(createChallengeGameUseCaseProvider)(
      game,
      nickname: nickname,
    );
  }
}

/// Whether the create-game form shows all of its sections. Collapsed, the form
/// keeps only its summary line and the start button. Kept alive so the choice
/// survives leaving the home page and coming back; it is deliberately not
/// persisted — a reload starts expanded again.
@Riverpod(keepAlive: true)
class CreateGameFormExpanded extends _$CreateGameFormExpanded {
  @override
  bool build() => true;

  void toggle() {
    state = !state;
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
