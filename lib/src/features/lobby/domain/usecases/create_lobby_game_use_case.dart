import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

class CreateLobbyGameUseCase {
  const CreateLobbyGameUseCase({required this._repository});

  final LobbyRepository _repository;

  /// [screenCapable] is the creator's declaration for a recorded game; null
  /// for an unrecorded one, which declares nothing.
  Future<Game> call({required Game game, bool? screenCapable}) =>
      _repository.createGame(game, screenCapable: screenCapable);
}
