import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';

class GetPlayersTopEarnersUseCase {
  const GetPlayersTopEarnersUseCase({required this._repository});

  final PlayersRepository _repository;

  Future<PlayersTopEarners> call() => _repository.getTopEarners();
}
