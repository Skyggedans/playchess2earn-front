import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

abstract interface class TournamentsRepository {
  Future<TournamentPage> getSchedule(TournamentScheduleFilter filter);

  Future<List<TournamentDay>> getCalendar({
    required DateTime from,
    required DateTime to,
  });

  /// Resolves a `/t/{slug}` invite link to the tournament it points at.
  Future<String> resolveCode(String slug);

  Future<Tournament> getTournament(String tournamentId);

  Future<TournamentStandingsPage> getStandings({
    required String tournamentId,
    String? query,
    int page,
    int size,
  });

  Future<List<TournamentLeaderRow>> getLeaderboard({
    GameSpeedClass? speed,
    int limit,
  });

  Future<TournamentRecord> getRecord();

  /// The server-owned terms of creating a tournament.
  Future<TournamentConfig> getConfig();

  Future<List<TournamentBoard>> getBoards(String tournamentId);

  /// What the tournament is reaching, for the sponsor panel.
  Future<TournamentReach> getReach(String tournamentId);

  Future<TournamentEligibility> getEligibility(String tournamentId);

  Future<Tournament> create(TournamentDraft draft);

  Future<Tournament> join({required String tournamentId, String? inviteToken});

  Future<Tournament> leave(String tournamentId);

  /// Ask to be told when it starts, without entering — and the other way back.
  Future<Tournament> remind(String tournamentId);

  Future<Tournament> forget(String tournamentId);

  Future<Tournament> pause(String tournamentId);

  Future<Tournament> resume(String tournamentId);

  Future<Tournament> cancel(String tournamentId);
}
