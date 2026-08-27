import 'package:playchess2earn/src/features/user/data/api/profile_games_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/profile_game_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/game_pgn_request.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_games_repository.dart';

class ProfileGamesRepositoryImpl implements ProfileGamesRepository {
  ProfileGamesRepositoryImpl({required this._api});

  final ProfileGamesApi _api;

  @override
  Future<List<ProfileGame>> getUserGames(int userId) async {
    final models = await _api.getUserGames(userId: userId);

    return models.map(profileGameModelToEntity).toList();
  }

  @override
  Future<String> exportPgn(List<String> gameIds) =>
      _api.exportPgn(request: GamePgnRequestModel(gameIds: gameIds));
}
