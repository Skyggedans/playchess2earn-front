import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';

abstract interface class PlayersRepository {
  Future<Players> getPlayers({
    required int pageNumber,
    required int pageSize,
    PlayersSort? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  });

  Future<PlayersStats> getStats();
}
