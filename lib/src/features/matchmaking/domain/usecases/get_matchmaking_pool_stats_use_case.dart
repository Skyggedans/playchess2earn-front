import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class GetMatchmakingPoolStatsUseCase {
  const GetMatchmakingPoolStatsUseCase({required this._repository});

  final MatchmakingRepository _repository;

  Future<MatchmakingPoolStats> call(Game draft) => _repository.poolStats(draft);
}
