import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/spectators_repository.dart';

class FetchSpectatorsSnapshotUseCase {
  const FetchSpectatorsSnapshotUseCase({required this._repository});

  final SpectatorsRepository _repository;

  Future<GameAudience> call() => _repository.fetchSnapshot();
}
