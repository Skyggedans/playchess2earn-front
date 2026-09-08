import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/players/data/api/players_api.dart';
import 'package:playchess2earn/src/features/players/data/mappers/players_mapper.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';

class PlayersRepositoryImpl implements PlayersRepository {
  PlayersRepositoryImpl({required this._api, this._cancelToken});

  final PlayersApi _api;
  final CancelToken? _cancelToken;

  @override
  Future<Players> getPlayers({
    required int pageNumber,
    required int pageSize,
    PlayersSorting? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  }) async {
    final response = await _api.getPlayers(
      page: pageNumber,
      size: pageSize,
      sort: _sortParam(sorting),
      category: category?.wire,
      ratingMin: filter == null || filter.ratingMin == playersRatingMin
          ? null
          : filter.ratingMin,
      ratingMax: filter == null || filter.ratingMax == playersRatingMax
          ? null
          : filter.ratingMax,
      country: filter?.country?.isNotEmpty ?? false ? filter!.country : null,
      search: filter?.search?.isNotEmpty ?? false ? filter!.search : null,
      status: switch (filter?.status) {
        PlayerStatusFilter.online => 'online',
        PlayerStatusFilter.playing => 'playing',
        _ => null,
      },
      titles: _wire(filter?.titles.map((t) => t.wire)),
      speeds: _wire(filter?.speeds.map((s) => s.wire)),
      stakes: _wire(filter?.stakes.map((s) => s.wire)),
      cancelToken: _cancelToken,
    );

    return playersResponseToPlayers(response);
  }

  @override
  Future<PlayersStats> getStats() async {
    final model = await _api.stats(cancelToken: _cancelToken);

    return PlayersStats(total: model.total, online: model.online);
  }

  @override
  Future<PlayersTopEarners> getTopEarners() async {
    final model = await _api.topEarners(cancelToken: _cancelToken);

    return playersTopEarnersModelToEntity(model);
  }

  /// Null (omit the param) for an empty selection so the backend skips the filter.
  List<String>? _wire(Iterable<String>? values) {
    final list = values?.toList();

    return list == null || list.isEmpty ? null : list;
  }

  /// `<column>,<direction>`, and never null: the board always states its sort,
  /// which is how "biggest winners first" becomes the screen's default without
  /// changing the endpoint's own (rating).
  String? _sortParam(PlayersSorting? sorting) => sorting == null
      ? null
      : '${sorting.key.wire},${sorting.isAscending ? 'asc' : 'desc'}';
}
