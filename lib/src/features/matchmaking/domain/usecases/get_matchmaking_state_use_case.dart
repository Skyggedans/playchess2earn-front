import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class GetMatchmakingStateUseCase {
  const GetMatchmakingStateUseCase({required this._repository});

  final MatchmakingRepository _repository;

  Future<MatchmakingState> call() => _repository.current();
}
