import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

class GetLobbyGamesUseCase {
  const GetLobbyGamesUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<Lobby> call({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) => _repository.getGames(
    status: status,
    owner: owner,
    pageNumber: pageNumber,
    pageSize: pageSize,
    sorting: sorting,
    filter: filter,
  );
}
