import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

class AcceptLobbyGameUseCase {
  const AcceptLobbyGameUseCase({required this._repository});

  final LobbyRepository _repository;

  /// [screenCapable] is the joiner's declaration for a recorded game; null for
  /// an unrecorded one, which declares nothing.
  Future<Game> call({required String id, bool? screenCapable}) =>
      _repository.acceptGame(id, screenCapable: screenCapable);
}
