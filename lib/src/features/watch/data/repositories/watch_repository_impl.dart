import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/realtime_game_state_adapter.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/watch/data/api/watch_api.dart';
import 'package:playchess2earn/src/features/watch/data/mappers/watch_mapper.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_query.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_filter.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_repository.dart';

/// The grain money is stored at, so an exclusive bound can be expressed as an
/// inclusive one: "under 50" is "at most 49.99" when pools carry two decimals.
const _moneyStep = 0.01;

class WatchRepositoryImpl implements WatchRepository {
  WatchRepositoryImpl({required this._api, this._cancelToken});

  final WatchApi _api;
  final CancelToken? _cancelToken;

  @override
  Future<WatchHighlights> getHighlights() async {
    final response = await _api.getHighlights(cancelToken: _cancelToken);

    return watchHighlightsModelToWatchHighlights(response);
  }

  @override
  Future<List<GameState>> getLive(WatchQuery query) async {
    final response = await _api.getLive(
      variant: query.variant?.toModel().name,
      poolMin: _poolMin(query.pool),
      poolMax: _poolMax(query.pool),
      ratingMin: _ratingMin(query.rating),
      page: query.page,
      size: query.size,
      cancelToken: _cancelToken,
    );

    // The same decode the live topic uses — one contract, one mapper.
    return response.items.map(decodeRealtimeGameState).toList();
  }

  /// The wire form of [WatchPool]; [poolMatches] stays the definition of the
  /// bands, and these two translate it into the inclusive bounds the API takes.
  double? _poolMin(WatchPool bucket) => switch (bucket) {
    .any || .small => null,
    .medium => 50,
    .large => 200 + _moneyStep,
  };

  double? _poolMax(WatchPool bucket) => switch (bucket) {
    .any || .large => null,
    .small => 50 - _moneyStep,
    .medium => 200,
  };

  int? _ratingMin(WatchRating floor) => switch (floor) {
    .any => null,
    .r1300 => 1300,
    .r1450 => 1450,
  };
}
