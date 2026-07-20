import 'package:playchess2earn/src/features/user/data/api/trophies_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/trophy_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/trophy_repository.dart';

class TrophyRepositoryImpl implements TrophyRepository {
  TrophyRepositoryImpl({required this._api});

  final TrophiesApi _api;

  @override
  Future<List<Trophy>> getTrophies(int userId) async {
    final models = await _api.getTrophies(userId: userId);

    // Trophies this build has no copy for are dropped, not rendered blank.
    return models.where(isKnownTrophy).map(trophyModelToEntity).toList();
  }
}
