import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// One page of the standings table.
class GetTournamentStandingsUseCase {
  const GetTournamentStandingsUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<TournamentStandingsPage> call({
    required String tournamentId,
    String? query,
    int page = 0,
    int size = 25,
  }) => _repository.getStandings(
    tournamentId: tournamentId,
    query: query,
    page: page,
    size: size,
  );
}
