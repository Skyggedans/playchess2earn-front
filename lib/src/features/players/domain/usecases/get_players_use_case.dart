import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';

class GetPlayersUseCase {
  const GetPlayersUseCase({required this._repository});

  final PlayersRepository _repository;

  Future<Players> call({
    required int pageNumber,
    required int pageSize,
    PlayersSorting? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  }) => _repository.getPlayers(
    pageNumber: pageNumber,
    pageSize: pageSize,
    sorting: sorting,
    filter: filter,
    category: category,
  );
}
