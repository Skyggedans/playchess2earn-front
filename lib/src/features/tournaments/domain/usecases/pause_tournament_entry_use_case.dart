import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Steps out of the pairing pool without giving up the standing.
class PauseTournamentEntryUseCase {
  const PauseTournamentEntryUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call(String tournamentId) =>
      _repository.pause(tournamentId);
}
