import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';
import 'package:playchess2earn/src/features/players/data/models/players.dart';
import 'package:playchess2earn/src/features/players/data/models/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_presence.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';

import 'players_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<PlayerModel, Player>(
    fields: [
      Field('joinedAt', custom: PlayersMapper.joinedAt),
      Field('isFollowing', from: 'following'),
    ],
  ),
  MapType<PlayersResponse, Players>(),
  MapType<PlayersStatsModel, PlayersStats>(),
  MapType<PlayerEarnerRowModel, PlayerEarnerRow>(),
  MapType<PlayersTopEarnersModel, PlayersTopEarners>(),
], converters: _playersConverters)
class PlayersMapper extends $PlayersMapper {
  static DateTime? joinedAt(PlayerModel model) => model.joinedAt == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(model.joinedAt!);
}

const _playersConverters = [
  TypeConverter<PlayerModelPresence, PlayerPresence>(
    playerModelPresenceToPlayerPresence,
  ),
  TypeConverter<PageModel<PlayerModel>, Page<Player, PlayersSort>>(
    pageModelWithPlayerModelToPage,
  ),
  TypeConverter<List<PlayerEarnerRowModel>, IList<PlayerEarnerRow>>(
    playerEarnerRowModelsToRows,
  ),
];

PlayerPresence playerModelPresenceToPlayerPresence(
  PlayerModelPresence source,
) => switch (source) {
  .ONLINE => .online,
  .IDLE => .idle,
  .PLAYING => .playing,
  .OFFLINE => .offline,
};

Player playerModelToEntity(PlayerModel source) =>
    PlayersMapper().convert<PlayerModel, Player>(source);

Players playersResponseToPlayers(PlayersResponse source) =>
    PlayersMapper().convert<PlayersResponse, Players>(source);

PlayersStats playersStatsModelToEntity(PlayersStatsModel source) =>
    PlayersMapper().convert<PlayersStatsModel, PlayersStats>(source);

PlayersTopEarners playersTopEarnersModelToEntity(
  PlayersTopEarnersModel source,
) => PlayersMapper().convert<PlayersTopEarnersModel, PlayersTopEarners>(source);

PlayerEarnerRow playerEarnerRowModelToEntity(PlayerEarnerRowModel source) =>
    PlayersMapper().convert<PlayerEarnerRowModel, PlayerEarnerRow>(source);

/// The list arrives as a plain `List` and the entity holds an `IList`, which
/// auto_mappr will not bridge on its own.
IList<PlayerEarnerRow> playerEarnerRowModelsToRows(
  List<PlayerEarnerRowModel> source,
) => source.map(playerEarnerRowModelToEntity).toIList();

Page<Player, PlayersSort> pageModelWithPlayerModelToPage(
  PageModel<PlayerModel> source,
) {
  return Page(
    totalPages: source.totalPages,
    totalElements: source.totalElements,
    content: source.content.map(playerModelToEntity).toIList(),
    number: source.number,
    sorting: null,
  );
}
