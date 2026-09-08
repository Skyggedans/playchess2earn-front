import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/players/data/api/players_api.dart';
import 'package:playchess2earn/src/features/players/data/models/players.dart';
import 'package:playchess2earn/src/features/players/data/models/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/data/repositories/players_repository_impl.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';

/// The half of the sort contract that lives on this side of the wire.
///
/// The backend refuses a sort key it does not serve, so a typo here is a 400 on
/// a page that otherwise works. These are the exact strings it accepts.
class _RecordingApi implements PlayersApi {
  Map<String, Object?> lastCall = const {};

  @override
  Future<PlayersResponse> getPlayers({
    int? page,
    int? size,
    String? sort,
    int? ratingMin,
    int? ratingMax,
    String? country,
    String? search,
    String? status,
    List<String>? titles,
    List<String>? speeds,
    List<String>? stakes,
    String? category,
    CancelToken? cancelToken,
  }) async {
    lastCall = {
      'sort': sort,
      'ratingMin': ratingMin,
      'ratingMax': ratingMax,
      'titles': titles,
      'search': search,
      'status': status,
    };

    return PlayersResponse(page: _emptyPage);
  }

  @override
  Future<PlayersStatsModel> stats({CancelToken? cancelToken}) async =>
      const PlayersStatsModel(total: 0, online: 0);

  @override
  Future<PlayersTopEarnersModel> topEarners({CancelToken? cancelToken}) async =>
      const PlayersTopEarnersModel(period: 'week');
}

const _sort = SortModel(empty: true, sorted: false, unsorted: true);

final _emptyPage = PageModel<PlayerModel>(
  totalPages: 0,
  totalElements: 0,
  content: const [],
  pageable: PageableModel(
    pageNumber: 0,
    pageSize: 12,
    offset: 0,
    paged: true,
    unpaged: false,
    sort: _sort,
  ),
  empty: true,
  first: true,
  last: true,
  number: 0,
  numberOfElements: 0,
  size: 12,
  sort: _sort,
);

void main() {
  late _RecordingApi api;
  late PlayersRepositoryImpl repository;

  setUp(() {
    api = _RecordingApi();
    repository = PlayersRepositoryImpl(api: api);
  });

  Future<Object?> paramFor(String key, {PlayersSorting? sorting}) async {
    await repository.getPlayers(pageNumber: 0, pageSize: 12, sorting: sorting);

    return api.lastCall[key];
  }

  test('every sort key travels as the property the endpoint accepts', () async {
    expect(
      await paramFor('sort', sorting: (key: .earned, isAscending: false)),
      'earned,desc',
    );
    expect(
      await paramFor('sort', sorting: (key: .rating, isAscending: false)),
      'rating,desc',
    );
    expect(
      await paramFor('sort', sorting: (key: .winPct, isAscending: false)),
      'winPct,desc',
    );
    expect(
      await paramFor('sort', sorting: (key: .games, isAscending: false)),
      'games,desc',
    );
    expect(
      await paramFor('sort', sorting: (key: .joined, isAscending: false)),
      'joinedAt,desc',
    );
  });

  test('ascending is a direction, not a different key', () async {
    expect(
      await paramFor('sort', sorting: (key: .earned, isAscending: true)),
      'earned,asc',
    );
  });

  test('the board always states its sort', () async {
    expect(
      await paramFor('sort', sorting: playersDefaultSorting),
      'earned,desc',
    );
  });

  test('a default rating range is omitted rather than sent', () async {
    await repository.getPlayers(
      pageNumber: 0,
      pageSize: 12,
      filter: const PlayerFilter(),
    );

    expect(api.lastCall['ratingMin'], isNull);
    expect(api.lastCall['ratingMax'], isNull);
  });

  test('a narrowed rating range is sent', () async {
    await repository.getPlayers(
      pageNumber: 0,
      pageSize: 12,
      filter: const PlayerFilter(ratingMin: 1600, ratingMax: 2200),
    );

    expect(api.lastCall['ratingMin'], 1600);
    expect(api.lastCall['ratingMax'], 2200);
  });

  test('an empty title selection is omitted, a WIM chip is sent', () async {
    await repository.getPlayers(pageNumber: 0, pageSize: 12);

    expect(api.lastCall['titles'], isNull);

    await repository.getPlayers(
      pageNumber: 0,
      pageSize: 12,
      filter: const PlayerFilter(titles: {PlayerTitle.wim}),
    );

    expect(api.lastCall['titles'], ['WIM']);
  });
}
