import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Pulls a tournament that has not started and refunds every escrow under it.
class CancelTournamentUseCase {
  const CancelTournamentUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call(String tournamentId) =>
      _repository.cancel(tournamentId);
}
