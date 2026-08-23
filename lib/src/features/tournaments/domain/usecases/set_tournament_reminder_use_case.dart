import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Asks to be told when a tournament starts, without entering it.
class SetTournamentReminderUseCase {
  const SetTournamentReminderUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call(String tournamentId) =>
      _repository.remind(tournamentId);
}
