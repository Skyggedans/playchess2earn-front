import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

/// The signed-in user's own pending challenges — waiting lobby games of the
/// challenge type they sent, newest first.
class GetOutgoingChallengesUseCase {
  const GetOutgoingChallengesUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<List<Game>> call() => _repository.getOutgoingChallenges();
}
