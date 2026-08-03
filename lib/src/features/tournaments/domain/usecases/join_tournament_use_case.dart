import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Registers the signed-in player, escrowing an entry fee if there is one.
class JoinTournamentUseCase {
  const JoinTournamentUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call({
    required String tournamentId,
    String? inviteToken,
  }) => _repository.join(tournamentId: tournamentId, inviteToken: inviteToken);
}
