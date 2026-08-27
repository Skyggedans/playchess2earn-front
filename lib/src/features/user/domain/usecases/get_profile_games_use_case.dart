import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_games_repository.dart';

class GetProfileGamesUseCase {
  const GetProfileGamesUseCase({required this._repository});

  final ProfileGamesRepository _repository;

  Future<List<ProfileGame>> call({required int userId}) =>
      _repository.getUserGames(userId);
}
