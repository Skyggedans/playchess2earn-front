import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';

abstract interface class ReputationRepository {
  Future<Reputation> getReputation({required int userId});

  Future<List<ReputationEvent>> getEvents({required int userId});
}
