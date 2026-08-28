import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Reads what a tournament is reaching — the numbers a sponsor is buying.
class GetTournamentReachUseCase {
  const GetTournamentReachUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<TournamentReach> call(String tournamentId) =>
      _repository.getReach(tournamentId);
}
