import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/game_adapter.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/mappers/lobby_mapper.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

class LobbyRepositoryImpl implements LobbyRepository {
  LobbyRepositoryImpl({required this._remoteDataSource});

  final LobbyRemoteDataSource _remoteDataSource;

  @override
  Future<Game> acceptGame(String id, {bool? screenCapable}) async {
    final response = await _remoteDataSource.acceptGame(
      id: id,
      screenCapable: screenCapable,
    );

    return decodeRestGame(response);
  }

  @override
  Future<void> cancelAllChallenges() async {
    await _remoteDataSource.cancelAllChallenges();
  }

  @override
  Future<void> cancelGame(String id) async {
    await _remoteDataSource.cancelGame(id: id);
  }

  /// The declaration is set after mapping: the draft does not carry it, and
  /// auto_mappr leaves a target field with no source at its default.
  @override
  Future<Game> createGame(Game game, {bool? screenCapable}) async {
    final response = await _remoteDataSource.createGame(
      request: gameToCreateGameRequest(
        game,
      ).copyWith(screenCapable: screenCapable),
    );

    return decodeRestGame(response);
  }

  @override
  Future<Game> getGameById(String id) async {
    final response = await _remoteDataSource.getGameById(id: id);

    return decodeRestGame(response);
  }

  @override
  Future<List<Game>> getIncomingChallenges() async {
    final response = await _remoteDataSource.getIncomingChallenges();

    return response.map(decodeRestGame).toList();
  }

  @override
  Future<List<Game>> getOutgoingChallenges() async {
    final response = await _remoteDataSource.getOutgoingChallenges();

    return response.map(decodeRestGame).toList();
  }

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async {
    // The one place that knows the wire's units and spellings: a Duration is
    // milliseconds on this API, and the enums travel as their backend names.
    final response = await _remoteDataSource.getGames(
      status: gameStatusToGameModelStatus(status ?? .waiting),
      owner: owner,
      pageNumber: pageNumber,
      pageSize: pageSize,
      sort: sorting?.query,
      variant: filter?.variant?.toModel().name,
      speed: filter?.speed?.toModel().name,
      timeMs: filter?.time?.inMilliseconds,
      timeIncrementMs: filter?.timeIncrement?.inMilliseconds,
      bet: filter?.stake,
      recordable: filter?.isRecordable,
    );

    return lobbyResponseToLobby(response);
  }

  @override
  Future<Game> setCommission(String id, double commission) async {
    final response = await _remoteDataSource.setCommission(
      request: SetCommissionRequest(id: id, commission: commission),
    );

    return decodeRestGame(response);
  }
}
