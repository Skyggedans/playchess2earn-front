import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_query.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_repository.dart';

class GetLiveGamesUseCase {
  const GetLiveGamesUseCase({required this._repository});

  final WatchRepository _repository;

  Future<List<GameState>> call(WatchQuery query) => _repository.getLive(query);
}
