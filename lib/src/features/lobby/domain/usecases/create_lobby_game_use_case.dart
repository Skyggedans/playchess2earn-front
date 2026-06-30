import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

class CreateLobbyGameUseCase {
  const CreateLobbyGameUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<Game> call({required Game game}) => _repository.createGame(game);
}
