import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Rejoins the pairing pool.
class ResumeTournamentEntryUseCase {
  const ResumeTournamentEntryUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call(String tournamentId) =>
      _repository.resume(tournamentId);
}
