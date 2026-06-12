import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Submits a finished create-game draft. The form always produces a public
/// game; persistence is a port — the lobby provides it (the created game
/// enters the lobby's waiting list).
class CreatePublicGameUseCase {
  const CreatePublicGameUseCase({
    required Future<Game> Function(Game) createGame,
  }) : _createGame = createGame;

  final Future<Game> Function(Game) _createGame;

  /// Stamps [draft] as a public game, submits it and returns the created
  /// entity.
  Future<Game> call(Game draft) => _createGame(draft.copyWith(type: .public));
}
