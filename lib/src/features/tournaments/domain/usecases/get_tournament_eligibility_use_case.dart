import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Whether the viewer may enter, and which conditions are still in the way.
class GetTournamentEligibilityUseCase {
  const GetTournamentEligibilityUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<TournamentEligibility> call(String tournamentId) =>
      _repository.getEligibility(tournamentId);
}
