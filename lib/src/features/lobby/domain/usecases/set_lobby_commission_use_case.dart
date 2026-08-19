import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

/// Raises a waiting game's priority bid. [amount] is ADDED to the game's
/// existing commission — the backend reserves it from the caller's balance and
/// reorders the lobby, which is ranked by commission descending.
class SetLobbyCommissionUseCase {
  const SetLobbyCommissionUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<Game> call({required String id, required double amount}) =>
      _repository.setCommission(id, amount);
}
