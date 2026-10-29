import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/matchmaking_realtime_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/matchmaking_remote_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/mappers/matchmaking_mapper.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

class MatchmakingRepositoryImpl implements MatchmakingRepository {
  MatchmakingRepositoryImpl({required this._remoteDataSource});

  final MatchmakingRemoteDataSource _remoteDataSource;

  @override
  Future<MatchmakingState> current() async {
    final response = await _remoteDataSource.current();

    return matchmakingStateModelToEntity(response);
  }

  /// The declaration is set after mapping: the draft does not carry it, and
  /// auto_mappr leaves a target field with no source at its default.
  @override
  Future<MatchmakingState> startSearch(
    Game draft, {
    bool? screenCapable,
  }) async {
    final response = await _remoteDataSource.startSearch(
      gameToMatchmakingSearchRequest(
        draft,
      ).copyWith(screenCapable: screenCapable),
    );

    return matchmakingStateModelToEntity(response);
  }

  @override
  Future<MatchmakingState> cancelSearch() async {
    final response = await _remoteDataSource.cancelSearch();

    return matchmakingStateModelToEntity(response);
  }

  @override
  Future<MatchmakingState> accept(String pairingId) async {
    final response = await _remoteDataSource.accept(pairingId);

    return matchmakingStateModelToEntity(response);
  }

  @override
  Future<MatchmakingState> decline(String pairingId) async {
    final response = await _remoteDataSource.decline(pairingId);

    return matchmakingStateModelToEntity(response);
  }
}

class MatchmakingUpdatesRepositoryImpl implements MatchmakingUpdatesRepository {
  MatchmakingUpdatesRepositoryImpl({required this._updatesDataSource});

  final MatchmakingRealtimeDataSource Function(int userId) _updatesDataSource;

  @override
  Stream<MatchmakingState> watchState(int userId) {
    return _updatesDataSource(
      userId,
    ).watchState().map(matchmakingStateModelToEntity);
  }
}
