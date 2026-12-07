import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Registers the signed-in player, escrowing an entry fee if there is one.
///
/// Every way into a tournament — its page, its lobby row, an invite — comes
/// through here, so this is where GA4 hears of a join (EG-871), and only of
/// one the server accepted.
class JoinTournamentUseCase {
  const JoinTournamentUseCase({
    required this._repository,
    required this._analytics,
  });

  final TournamentsRepository _repository;
  final Analytics _analytics;

  Future<Tournament> call({
    required String tournamentId,
    String? inviteToken,
  }) async {
    final tournament = await _repository.join(
      tournamentId: tournamentId,
      inviteToken: inviteToken,
    );

    _analytics.log(AnalyticsEvent.tournamentJoin);

    return tournament;
  }
}
