import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Per-day counts for the month calendar and the week-timeline column heads.
class GetTournamentCalendarUseCase {
  const GetTournamentCalendarUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<List<TournamentDay>> call({
    required DateTime from,
    required DateTime to,
  }) => _repository.getCalendar(from: from, to: to);
}
