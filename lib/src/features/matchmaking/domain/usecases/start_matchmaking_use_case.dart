import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class StartMatchmakingUseCase {
  const StartMatchmakingUseCase({required this._repository});

  final MatchmakingRepository _repository;

  /// [screenCapable] is the searcher's declaration for a recorded search; null
  /// for an unrecorded one, which declares nothing.
  Future<MatchmakingState> call(Game draft, {bool? screenCapable}) =>
      _repository.startSearch(draft, screenCapable: screenCapable);
}
