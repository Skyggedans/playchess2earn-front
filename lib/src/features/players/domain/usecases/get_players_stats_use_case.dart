import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';

class GetPlayersStatsUseCase {
  const GetPlayersStatsUseCase({required this._repository});

  final PlayersRepository _repository;

  Future<PlayersStats> call() => _repository.getStats();
}
