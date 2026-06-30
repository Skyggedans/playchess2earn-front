import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';

class WatchGameStateUseCase {
  const WatchGameStateUseCase({required this._repository});

  final GameRepository _repository;

  Stream<GameState> call() => _repository.watchState();
}
