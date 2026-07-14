import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/reputation_repository.dart';

class GetReputationEventsUseCase {
  const GetReputationEventsUseCase({required this._repository});

  final ReputationRepository _repository;

  Future<List<ReputationEvent>> call({required int userId}) =>
      _repository.getEvents(userId: userId);
}
