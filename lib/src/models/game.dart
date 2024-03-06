// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

part 'game.freezed.dart';
part 'game.g.dart';

GameModel deserializeGameStateModel(Map<String, dynamic> json) =>
    GameModel.fromJson(json);

enum GameInteractionModelAction {
  OFFER,
  CONFIRM,
  CANCEL,
}

enum GameInteractionModelInteraction {
  DRAW,
  GIVE_UP,
  REVERT_MOVE,
  CANCEL_GAME,
  REMATCH,
}

enum GameMoveStatus {
  MOVE,
  REVERT_MOVE,
}

enum GameStateModelSide {
  WHITE,
  BLACK,
}

enum GameStateModelStatus {
  CANCEL,
  DRAW,
  FINISH,
  GIVE_UP,
  OFFER_DRAW,
  OFFER_REVERT_MOVE,
  PROGRESS,
  RESIGN,
  REVERT_MOVE,
  START,
  TIMEOUT,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class MoveModel with _$MoveModel {
  const factory MoveModel({
    @JsonKey(name: 'f') String? fromSquare,
    @JsonKey(name: 't') String? toSquare,
    @JsonKey(name: 'u') String? uci,
    @JsonKey(name: 's') String? san,
    @JsonKey(name: 'p') String? promotion,
  }) = _MoveModel;

  const MoveModel._();

  factory MoveModel.fromEntity(Move entity) => GameMapper().convert(entity);

  factory MoveModel.fromJson(Map<String, dynamic> json) =>
      _$MoveModelFromJson(json);

  Move toEntity() => GameMapper().convert(this);
}

@Freezed(
  copyWith: false,
  equal: false,
)
class GameInteractionModel with _$GameInteractionModel {
  const factory GameInteractionModel({
    required GameInteractionModelAction action,
    required GameInteractionModelInteraction interaction,
  }) = _GameInteractionModel;

  const GameInteractionModel._();

  factory GameInteractionModel.declineDraw() => const GameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory GameInteractionModel.cancelGame() => const GameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.CANCEL_GAME,
      );

  factory GameInteractionModel.declineRematch() => const GameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
        interaction: GameInteractionModelInteraction.REMATCH,
      );

  factory GameInteractionModel.declineRevertMove() =>
      const GameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
        interaction: GameInteractionModelInteraction.REVERT_MOVE,
      );

  factory GameInteractionModel.acceptDraw() => const GameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory GameInteractionModel.acceptRematch() => const GameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.REMATCH,
      );

  factory GameInteractionModel.acceptRevertMove() => const GameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.REVERT_MOVE,
      );

  factory GameInteractionModel.fromJson(Map<String, dynamic> json) =>
      _$GameInteractionModelFromJson(json);

  factory GameInteractionModel.giveUp() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.GIVE_UP,
      );

  factory GameInteractionModel.offerDraw() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory GameInteractionModel.offerRematch() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.REMATCH,
      );

  factory GameInteractionModel.offerRevertMove() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.REVERT_MOVE,
      );
}

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: true,
  toJson: false,
)
class GameStateModel with _$GameStateModel {
  const factory GameStateModel({
    String? id,
    @JsonKey(name: 'bp') String? blackPlayerNickname,
    @JsonKey(name: 'c') GameStateModelSide? currentSide,
    @JsonKey(name: 'gt') GameModelTime? gameTime,
    @JsonKey(name: 'lm') MoveModel? lastMove,
    @JsonKey(name: 'l') GameModel? lobby,
    @JsonKey(name: 'm') List<MoveModel>? moves,
    @JsonKey(name: 'on') String? offerNickname,
    @JsonKey(name: 's') GameStateModelStatus? status,
    @JsonKey(name: 'tw') int? timeWhitePlayer,
    @JsonKey(name: 'tb') int? timeBlackPlayer,
    @JsonKey(name: 't') int? time,
    @JsonKey(name: 'ti') int? timeIncrement,
    @JsonKey(name: 'wp') String? whitePlayerNickname,
    @JsonKey(name: 'w') GameStateModelSide? winnerSide,
    @JsonKey(name: 'tp') @Default(0) int timesPlayed,
    @JsonKey(name: 'v') @Default(0) int viewers,
    @JsonKey(name: 'b') @Default(0) int bets,
    @JsonKey(name: 'hm') @Default(0) int halfMoves,
    @JsonKey(name: 'fm') @Default(1) int fullMoves,
    @JsonKey(name: 'bs') @Default(0) int blackPlayerScore,
    @JsonKey(name: 'ws') @Default(0) int whitePlayerScore,
    @JsonKey(name: 'ro') @Default(false) bool rematchOffered,
  }) = _GameStateModel;

  const GameStateModel._();

  factory GameStateModel.fromJson(Map<String, dynamic> json) =>
      _$GameStateModelFromJson(json);

  GameState toEntity() => GameMapper().convert(this);
}

@AutoMappr(
  [
    MapType<GameStateModel, GameState>(
      fields: [
        Field('lobbyGame', from: 'lobby'),
        Field('blackPlayerTime', from: 'timeBlackPlayer'),
        Field('whitePlayerTime', from: 'timeWhitePlayer'),
        // Field('offererNickname', from: 'offerNickname'),
        Field('receivedAt', custom: GameMapper.getReceivedAt),
      ],
    ),
    MapType<MoveModel, Move>(
      fields: [
        Field('from', from: 'fromSquare'),
        Field('to', from: 'toSquare'),
      ],
    ),
    MapType<Move, MoveModel>(
      fields: [
        Field('fromSquare', from: 'from'),
        Field('toSquare', from: 'to'),
      ],
    ),
  ],
  converters: converters,
)
class GameMapper extends $GameMapper {
  static DateTime getReceivedAt(_) => DateTime.now();
}
