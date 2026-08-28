import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/data/api/tournaments_api.dart';
import 'package:playchess2earn/src/features/tournaments/data/mappers/tournaments_mapper.dart';
import 'package:playchess2earn/src/features/tournaments/data/models/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

class TournamentsRepositoryImpl implements TournamentsRepository {
  TournamentsRepositoryImpl({required this._api});

  final TournamentsApi _api;

  @override
  Future<TournamentPage> getSchedule(TournamentScheduleFilter filter) async {
    final model = await _api.getSchedule(
      from: filter.from.millisecondsSinceEpoch,
      to: filter.to.millisecondsSinceEpoch,
      variant: _name(filter.variant?.toModel()),
      speed: _name(filter.speed?.toModel()),
      source: _name(encodeTournamentSourceOrNull(filter.source)),
      prizeModel: _name(encodeTournamentPrizeModelOrNull(filter.prizeModel)),
      minDurationMins: filter.minDurationMins,
      maxDurationMins: filter.maxDurationMins,
      query: filter.query,
      joinedOnly: filter.isJoinedOnly,
      page: filter.page,
      size: filter.size,
    );

    return tournamentPageModelToEntity(model);
  }

  @override
  Future<List<TournamentDay>> getCalendar({
    required DateTime from,
    required DateTime to,
  }) async {
    final models = await _api.getCalendar(
      from: from.millisecondsSinceEpoch,
      to: to.millisecondsSinceEpoch,
    );

    return tournamentDaysToEntities(models);
  }

  @override
  Future<String> resolveCode(String slug) async {
    final model = await _api.getByCode(slug);

    return model.id;
  }

  @override
  Future<Tournament> getTournament(String tournamentId) async {
    final model = await _api.getTournament(tournamentId);

    return tournamentModelToEntity(model);
  }

  @override
  Future<TournamentStandingsPage> getStandings({
    required String tournamentId,
    String? query,
    int page = 0,
    int size = 25,
  }) async {
    final model = await _api.getStandings(
      tournamentId,
      query: query,
      page: page,
      size: size,
    );

    return tournamentStandingsModelToEntity(model);
  }

  @override
  Future<List<TournamentLeaderRow>> getLeaderboard({
    GameSpeedClass? speed,
    int limit = 10,
  }) async {
    final models = await _api.getLeaderboard(
      speed: _name(speed?.toModel()),
      limit: limit,
    );

    return tournamentLeadersToEntities(models);
  }

  @override
  Future<TournamentRecord> getRecord() async {
    final model = await _api.getRecord();

    return tournamentRecordModelToEntity(model);
  }

  @override
  Future<TournamentConfig> getConfig() async {
    final model = await _api.getConfig();

    return tournamentConfigModelToEntity(model);
  }

  @override
  Future<List<TournamentBoard>> getBoards(String tournamentId) async {
    final models = await _api.getBoards(tournamentId);

    return tournamentBoardsToEntities(models);
  }

  @override
  Future<TournamentReach> getReach(String tournamentId) async {
    final model = await _api.getReach(tournamentId);

    return tournamentReachModelToEntity(model);
  }

  @override
  Future<TournamentEligibility> getEligibility(String tournamentId) async {
    final model = await _api.getEligibility(tournamentId);

    return tournamentEligibilityModelToEntity(model);
  }

  @override
  Future<Tournament> create(TournamentDraft draft) async {
    final model = await _api.createTournament(tournamentDraftToModel(draft));

    return tournamentModelToEntity(model);
  }

  @override
  Future<Tournament> join({
    required String tournamentId,
    String? inviteToken,
  }) async {
    final model = await _api.join(
      tournamentId,
      TournamentJoinModel(inviteToken: inviteToken),
    );

    return tournamentModelToEntity(model);
  }

  @override
  Future<Tournament> leave(String tournamentId) async {
    final model = await _api.leave(tournamentId);

    return tournamentModelToEntity(model);
  }

  @override
  Future<Tournament> remind(String tournamentId) async {
    final model = await _api.remind(tournamentId);

    return tournamentModelToEntity(model);
  }

  @override
  Future<Tournament> forget(String tournamentId) async {
    final model = await _api.forget(tournamentId);

    return tournamentModelToEntity(model);
  }

  @override
  Future<Tournament> pause(String tournamentId) async {
    final model = await _api.pause(tournamentId);

    return tournamentModelToEntity(model);
  }

  @override
  Future<Tournament> resume(String tournamentId) async {
    final model = await _api.resume(tournamentId);

    return tournamentModelToEntity(model);
  }

  @override
  Future<Tournament> cancel(String tournamentId) async {
    final model = await _api.cancelTournament(tournamentId);

    return tournamentModelToEntity(model);
  }

  /// Enum query params travel as the wire's own SCREAMING_CASE name, which is
  /// what the server's `@RequestParam` binder expects. Null stays null so an
  /// unset filter is absent from the query string rather than sent empty.
  String? _name(Enum? value) => value?.name;
}
