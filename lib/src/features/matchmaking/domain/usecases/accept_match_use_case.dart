import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

/// Confirms the stake for one offer. The escrow is taken here, not when the
/// search started.
class AcceptMatchUseCase {
  const AcceptMatchUseCase({required this._repository});

  final MatchmakingRepository _repository;

  Future<MatchmakingState> call({required String pairingId}) =>
      _repository.accept(pairingId);
}
