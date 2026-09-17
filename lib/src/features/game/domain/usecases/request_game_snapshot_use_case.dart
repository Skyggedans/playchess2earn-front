import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';

/// Asks the server for the game's full state again, delivered as a frame on
/// the state stream — what the board needs when a frame left it out of step
/// with the server and no undo-and-replay could bring it back.
class RequestGameSnapshotUseCase {
  const RequestGameSnapshotUseCase({required this._repository});

  final GameRepository _repository;

  void call() => _repository.requestSnapshot();
}
