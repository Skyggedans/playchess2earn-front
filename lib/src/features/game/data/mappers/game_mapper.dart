import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/entities/position_evaluation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_rating.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_type.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/user_adapter.dart';

import 'game_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GameModel, Game>(
    fields: [
      Field('opponentRatingRangeMin', from: 'ratingRangeMin'),
      Field('opponentRatingRangeMax', from: 'ratingRangeMax'),
    ],
  ),
  MapType<StompGameModel, Game>(
    fields: [
      Field('opponentRatingRangeMin', from: 'ratingRangeMin'),
      Field('opponentRatingRangeMax', from: 'ratingRangeMax'),
    ],
  ),
  MapType<StompGameStateModel, GameState>(
    fields: [
      Field('lobbyGame', from: 'lobby'),
      // Field('offererNickname', from: 'offerNickname'),
      Field('receivedAt', custom: GameMapper.getReceivedAt),
    ],
  ),
  MapType<StompPositionEvaluationModel, PositionEvaluation>(),
  MapType<StompMoveModel, Move>(
    fields: [
      Field('from', from: 'fromSquare'),
      Field('to', from: 'toSquare'),
    ],
  ),
  MapType<Move, StompMoveModel>(
    fields: [
      Field('evaluation', ignore: true),
      Field('fromSquare', from: 'from'),
      Field('toSquare', from: 'to'),
    ],
  ),
], converters: _gameConverters)
class GameMapper extends $GameMapper {
  static DateTime getReceivedAt(_) => DateTime.now();
}

const _gameConverters = [
  ...coreConverters,
  TypeConverter<UserModel, User>(decodeRestUser),
  TypeConverter<StompUserModel, User>(decodeRealtimeUser),
  TypeConverter<GameModelSide, GameSideSelection>(gameModelColorToGameSide),
  TypeConverter<GameModelType, GameType>(gameModelTypeToGameType),
  TypeConverter<GameModelVariant, GameVariant>(gameModelModeToGameVariant),
  TypeConverter<GameModelStatus, LobbyStatus>(gameModelStatusToGameStatus),
  TypeConverter<GameModelTimeLimit, GameTimeLimit>(
    gameModelTimeToGameTimeLimit,
  ),
  TypeConverter<GameModelRating, GameRating>(gameModelRatingToGameRating),
  TypeConverter<GameStateModelSide, GameSide>(gameStateModelSideToGameSide),
  TypeConverter<GameStateModelStatus, GameStatus>(
    gameStateModelStatusToGameStatus,
  ),
  TypeConverter<StompGameModel, Game>(stompGameModelToGame),
];

Game gameModelToGame(GameModel source) =>
    GameMapper().convert<GameModel, Game>(source);

Game stompGameModelToGame(StompGameModel source) =>
    GameMapper().convert<StompGameModel, Game>(source);

GameState stompGameStateModelToGameState(StompGameStateModel source) =>
    GameMapper().convert<StompGameStateModel, GameState>(source);

Move stompMoveModelToMove(StompMoveModel source) =>
    GameMapper().convert<StompMoveModel, Move>(source);

StompMoveModel moveToStompMoveModel(Move source) =>
    GameMapper().convert<Move, StompMoveModel>(source);

GameSideSelection gameModelColorToGameSide(GameModelSide source) =>
    switch (source) {
      .BLACK => .black,
      .WHITE => .white,
      .RANDOM => .random,
    };

GameType gameModelTypeToGameType(GameModelType source) => switch (source) {
  .CHALLENGE => .challenge,
  .PUBLIC => .public,
};

GameVariant gameModelModeToGameVariant(GameModelVariant source) =>
    switch (source) {
      .ANTICHESS => .antiChess,
      .ATOMIC => .atomic,
      .CLASSIC => .classic,
      .CRAZY_HOUSE => .crazyHouse,
      .CHESS_960 => .chess960,
      .HORDE => .horde,
      .KING_OF_HILL => .kingOfTheHill,
      .RACING_KINGS => .racingKings,
      .THREE_CHECK => .threeCheck,
    };

LobbyStatus gameModelStatusToGameStatus(GameModelStatus source) =>
    switch (source) {
      .WAIT => .waiting,
      .ACCEPTED => .accepted,
      .CANCELED => .canceled,
    };

GameTimeLimit gameModelTimeToGameTimeLimit(GameModelTimeLimit source) =>
    switch (source) {
      .UNLIMITED => .unlimited,
      .LIMITED => .limited,
    };

GameRating gameModelRatingToGameRating(GameModelRating source) =>
    switch (source) {
      .CASUAL => .casual,
      .RATED => .rated,
    };

GameSide gameStateModelSideToGameSide(GameStateModelSide source) =>
    switch (source) {
      .BLACK => .black,
      .WHITE => .white,
    };

GameStatus gameStateModelStatusToGameStatus(GameStateModelStatus source) =>
    switch (source) {
      .CANCEL => .aborted,
      .DRAW => .drawn,
      .FINISH => .finished,
      .GIVE_UP => .givenUp,
      .OFFER_DRAW => .drawOffered,
      .OFFER_REVERT_MOVE => .revertMoveOffered,
      .PROGRESS => .inProgress,
      .RESIGN => .resigned,
      .REVERT_MOVE => .moveReverted,
      .START => .started,
      .TIMEOUT => .timedOut,
      .WAITING_FOR_OPPONENT => .waitingForOpponent,
    };
