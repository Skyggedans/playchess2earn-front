import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/reputation_repository.dart';

class GetReputationUseCase {
  const GetReputationUseCase({required this._repository});

  final ReputationRepository _repository;

  Future<Reputation> call({required int userId}) =>
      _repository.getReputation(userId: userId);
}
