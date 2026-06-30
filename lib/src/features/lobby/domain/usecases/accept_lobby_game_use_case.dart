import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

class AcceptLobbyGameUseCase {
  const AcceptLobbyGameUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<Game> call({required String id}) => _repository.acceptGame(id);
}
