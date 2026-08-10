import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class DeclineMatchUseCase {
  const DeclineMatchUseCase({required this._repository});

  final MatchmakingRepository _repository;

  Future<MatchmakingState> call({required String pairingId}) =>
      _repository.decline(pairingId);
}
