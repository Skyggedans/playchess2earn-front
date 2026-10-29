import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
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
      Field('disconnectGrace', custom: GameMapper.getDisconnectGrace),
      Field('firstMoveDueAt', custom: GameMapper.getFirstMoveDueAt),
      Field('firstMoveWindow', custom: GameMapper.getFirstMoveWindow),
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

  /// The frame carries the grace window in seconds; the app works in durations.
  static Duration? getDisconnectGrace(StompGameStateModel? source) {
    final seconds = source?.disconnectGraceSeconds;

    return seconds == null ? null : Duration(seconds: seconds);
  }

  /// The frame carries the first-move deadline as epoch millis.
  static DateTime? getFirstMoveDueAt(StompGameStateModel? source) {
    final millis = source?.firstMoveDueAt;

    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// The frame carries the first-move window in seconds.
  static Duration? getFirstMoveWindow(StompGameStateModel? source) {
    final seconds = source?.firstMoveSeconds;

    return seconds == null ? null : Duration(seconds: seconds);
  }
}

const _gameConverters = [
  ...coreConverters,
  TypeConverter<UserModel, User>(decodeRestUser),
  TypeConverter<StompUserModel, User>(decodeRealtimeUser),
  TypeConverter<GameModelSideSelection, GameSideSelection>(
    gameModelColorToGameSide,
  ),
  TypeConverter<GameModelType, GameType>(gameModelTypeToGameType),
  TypeConverter<GameStateModelConclusionReason, GameConclusionReason>(
    gameStateModelConclusionReasonToEntity,
  ),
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

GameSideSelection gameModelColorToGameSide(GameModelSideSelection source) =>
    switch (source) {
      .BLACK => .black,
      .WHITE => .white,
      .RANDOM => .random,
    };

GameType gameModelTypeToGameType(GameModelType source) => switch (source) {
  .CHALLENGE => .challenge,
  .PUBLIC => .public,
  .TOURNAMENT => .tournament,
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

GameConclusionReason gameStateModelConclusionReasonToEntity(
  GameStateModelConclusionReason source,
) => switch (source) {
  .CHECKMATE => .checkmate,
  .RESIGNATION => .resignation,
  .TIMEOUT => .timeout,
  .DISCONNECT => .disconnect,
  .AGREEMENT => .agreement,
  .STALEMATE => .stalemate,
  .FIFTY_MOVE => .fiftyMove,
  .INSUFFICIENT_MATERIAL => .insufficientMaterial,
  .ABORTED => .aborted,
  .NO_FIRST_MOVE => .noFirstMove,
  .TIMEOUT_INSUFFICIENT_MATERIAL => .timeoutInsufficientMaterial,
  .CAPTURE_LOST => .captureLost,
};

GameStatus gameStateModelStatusToGameStatus(GameStateModelStatus source) =>
    switch (source) {
      .CANCEL => .aborted,
      .DRAW => .drawn,
      .FINISH => .finished,
      .FORFEIT => .forfeited,
      .OFFER_DRAW => .drawOffered,
      // The server has it and never sends it: an offer rides on the finished
      // round's own status with the `ro` flag. Were it sent, the round is over.
      .OFFER_REMATCH => .finished,
      .OFFER_REVERT_MOVE => .revertMoveOffered,
      .PROGRESS => .inProgress,
      .RESIGN => .resigned,
      .REVERT_MOVE => .moveReverted,
      .START => .started,
      .TIMEOUT => .timedOut,
      .WAITING_FOR_OPPONENT => .waitingForOpponent,
    };
