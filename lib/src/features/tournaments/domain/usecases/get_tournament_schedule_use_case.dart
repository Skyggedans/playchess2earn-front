import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// One page of the lobby schedule for a window the caller already resolved.
class GetTournamentScheduleUseCase {
  const GetTournamentScheduleUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<TournamentPage> call(TournamentScheduleFilter filter) =>
      _repository.getSchedule(filter);
}
