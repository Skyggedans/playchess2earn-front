import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Withdraws the signed-in player. Refunds only before the arena starts.
class LeaveTournamentUseCase {
  const LeaveTournamentUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call(String tournamentId) =>
      _repository.leave(tournamentId);
}
