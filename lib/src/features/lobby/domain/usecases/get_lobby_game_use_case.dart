import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

/// One lobby game as the server has it now, whatever became of it — still
/// waiting, accepted, or canceled.
class GetLobbyGameUseCase {
  const GetLobbyGameUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<Game> call({required String id}) => _repository.getGameById(id);
}
