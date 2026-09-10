import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/spectators_repository.dart';

class WatchSpectatorsUseCase {
  const WatchSpectatorsUseCase({required this._repository});

  final SpectatorsRepository _repository;

  Stream<GameAudience> call() => _repository.watch();
}
