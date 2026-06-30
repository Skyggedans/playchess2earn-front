import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/spectators_repository.dart';

class FetchSpectatorsSnapshotUseCase {
  const FetchSpectatorsSnapshotUseCase({required this._repository});

  final SpectatorsRepository _repository;

  Future<IList<Spectator>> call() => _repository.fetchSnapshot();
}
