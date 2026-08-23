import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Drops a reminder previously set on a tournament.
class ClearTournamentReminderUseCase {
  const ClearTournamentReminderUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call(String tournamentId) =>
      _repository.forget(tournamentId);
}
