import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Reads the server-owned terms of creating a tournament.
class GetTournamentConfigUseCase {
  const GetTournamentConfigUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<TournamentConfig> call() => _repository.getConfig();
}
