import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetMissionPayoutSummaryUseCase {
  const GetMissionPayoutSummaryUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<MissionPayoutSummary> call(String tournamentId) =>
      _repository.missionPayoutSummary(tournamentId);
}
