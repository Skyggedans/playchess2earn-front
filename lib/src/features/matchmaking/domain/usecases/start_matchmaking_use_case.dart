import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class StartMatchmakingUseCase {
  const StartMatchmakingUseCase({required this._repository});

  final MatchmakingRepository _repository;

  Future<MatchmakingState> call(Game draft) => _repository.startSearch(draft);
}
