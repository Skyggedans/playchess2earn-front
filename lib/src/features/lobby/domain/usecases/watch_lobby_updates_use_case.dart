import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

class WatchLobbyUpdatesUseCase {
  const WatchLobbyUpdatesUseCase({required this._repository});

  final LobbyRepository _repository;

  Stream<Game> call() => _repository.watchUpdates();
}
