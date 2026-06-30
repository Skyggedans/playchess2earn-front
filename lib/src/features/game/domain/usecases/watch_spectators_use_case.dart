import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/spectators_repository.dart';

class WatchSpectatorsUseCase {
  const WatchSpectatorsUseCase({required this._repository});

  final SpectatorsRepository _repository;

  Stream<IList<Spectator>> call() => _repository.watch();
}
