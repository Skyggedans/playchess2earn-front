import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';

class WatchPulseUseCase {
  const WatchPulseUseCase({required this._repository});

  final RunningGamesRepository _repository;

  Stream<WatchPulse> call() => _repository.watchPulse();
}
