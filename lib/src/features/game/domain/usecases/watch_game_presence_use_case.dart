import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_presence_repository.dart';

class WatchGamePresenceUseCase {
  const WatchGamePresenceUseCase({required this._repository});

  final GamePresenceRepository _repository;

  Stream<GamePresence> call() => _repository.watch();
}
