import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class CancelMatchmakingUseCase {
  const CancelMatchmakingUseCase({required this._repository});

  final MatchmakingRepository _repository;

  Future<MatchmakingState> call() => _repository.cancelSearch();
}
