import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_rating.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_type.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show
        GameModel,
        GameModelRating,
        GameModelSide,
        GameModelStatus,
        GameModelTimeLimit,
        GameModelType,
        GameModelVariant;
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

import 'lobby_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<Game, CreateGameRequest>(
    fields: [
      Field('ratingRangeMin', from: 'opponentRatingRangeMin'),
      Field('ratingRangeMax', from: 'opponentRatingRangeMax'),
      Field('createdAt', ignore: true),
    ],
  ),
  MapType<LobbyResponse, Lobby>(
    fields: [Field('filteredTopic', from: 'topicFilterName')],
  ),
], converters: _lobbyConverters)
class LobbyMapper extends $LobbyMapper {}

Lobby lobbyResponseToLobby(LobbyResponse source) =>
    LobbyMapper().convert<LobbyResponse, Lobby>(source);

CreateGameRequest gameToCreateGameRequest(Game source) =>
    LobbyMapper().convert<Game, CreateGameRequest>(source);

const _lobbyConverters = [
  ...coreConverters,
  TypeConverter<GameSideSelection, GameModelSide>(gameSideToGameModelColor),
  TypeConverter<GameType, GameModelType>(gameTypeToGameModelType),
  TypeConverter<GameVariant, GameModelVariant>(gameVariantToGameModelMode),
  TypeConverter<LobbyStatus, GameModelStatus>(gameStatusToGameModelStatus),
  TypeConverter<GameTimeLimit, GameModelTimeLimit>(
    gameTimeLimitToGameModelTime,
  ),
  TypeConverter<GameRating, GameModelRating>(gameRatingToGameModelRating),
  TypeConverter<PageModel<GameModel>, Page<Game, LobbySorting>>(
    pageModelWithGameModelToPageWithGameAndLobbySorting,
  ),
];

GameModelSide gameSideToGameModelColor(GameSideSelection source) =>
    switch (source) {
      .black => .BLACK,
      .white => .WHITE,
      .random => .RANDOM,
    };

GameModelType gameTypeToGameModelType(GameType source) => switch (source) {
  .challenge => .CHALLENGE,
  .public => .PUBLIC,
};

GameModelVariant gameVariantToGameModelMode(GameVariant source) =>
    switch (source) {
      .antiChess => .ANTICHESS,
      .atomic => .ATOMIC,
      .chess960 => .CHESS_960,
      .classic => .CLASSIC,
      .crazyHouse => .CRAZY_HOUSE,
      .horde => .HORDE,
      .kingOfTheHill => .KING_OF_HILL,
      .racingKings => .RACING_KINGS,
      .threeCheck => .THREE_CHECK,
    };

GameModelStatus gameStatusToGameModelStatus(LobbyStatus source) =>
    switch (source) {
      .waiting => .WAIT,
      .accepted => .ACCEPTED,
      .canceled => .CANCELED,
    };

GameModelTimeLimit gameTimeLimitToGameModelTime(GameTimeLimit source) =>
    switch (source) {
      .unlimited => .UNLIMITED,
      .limited => .LIMITED,
    };

GameModelRating gameRatingToGameModelRating(GameRating source) =>
    switch (source) {
      .casual => .CASUAL,
      .rated => .RATED,
    };

Page<Game, LobbySorting> pageModelWithGameModelToPageWithGameAndLobbySorting(
  PageModel<GameModel> source,
) {
  return Page(
    totalPages: source.totalPages,
    totalElements: source.totalElements,
    content: source.content.map(gameModelToGame).toIList(),
    number: source.number,
    sorting: null,
  );
}
