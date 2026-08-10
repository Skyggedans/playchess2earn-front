import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class WatchMatchmakingUseCase {
  const WatchMatchmakingUseCase({required this._repository});

  final MatchmakingUpdatesRepository _repository;

  Stream<MatchmakingState> call({required int userId}) =>
      _repository.watchState(userId);
}
