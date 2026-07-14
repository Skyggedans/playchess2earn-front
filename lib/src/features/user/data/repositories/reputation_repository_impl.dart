import 'package:playchess2earn/src/features/user/data/api/reputation_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/reputation_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/reputation_repository.dart';

class ReputationRepositoryImpl implements ReputationRepository {
  ReputationRepositoryImpl({required this._api});

  final ReputationApi _api;

  @override
  Future<Reputation> getReputation({required int userId}) async {
    final model = await _api.getReputation(userId: userId);

    return reputationModelToEntity(model);
  }

  @override
  Future<List<ReputationEvent>> getEvents({required int userId}) async {
    final models = await _api.getEvents(userId: userId);

    return models.map(reputationEventModelToEntity).toList();
  }
}
