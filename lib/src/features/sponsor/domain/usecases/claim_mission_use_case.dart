import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Collects a finished mission's reward and returns the claim as it now stands
/// — paid, and with the code in it when the reward was one.
class ClaimMissionUseCase {
  const ClaimMissionUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<MissionClaim> call(int claimId) => _repository.claimMission(claimId);
}
