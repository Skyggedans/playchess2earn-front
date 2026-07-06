import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

/// The signed-in user's pending incoming challenges — waiting lobby games of
/// the challenge type aimed at them, newest first.
class GetIncomingChallengesUseCase {
  const GetIncomingChallengesUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<List<Game>> call() => _repository.getIncomingChallenges();
}
