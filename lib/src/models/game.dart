// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/game.auto_mappr.dart';
import 'package:playchess2earn/src/models/models.dart';

part 'game.freezed.dart';
part 'game.g.dart';

StompGameModel deserializeStompGameStateModel(Map<String, dynamic> json) =>
    StompGameModel.fromJson(json);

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
  WAITING_FOR_OPPONENT,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class StompMoveModel with _$StompMoveModel {
  const factory StompMoveModel({
    @JsonKey(name: 'f') String? fromSquare,
    @JsonKey(name: 't') String? toSquare,
    @JsonKey(name: 'u') String? uci,
    @JsonKey(name: 's') String? san,
    @JsonKey(name: 'p') String? promotion,
    @JsonKey(name: 'd') bool? isDrop,
    @JsonKey(name: 'n') int? number,
  }) = _StompMoveModel;

  const StompMoveModel._();

  factory StompMoveModel.fromEntity(Move entity) =>
      GameMapper().convert(entity);

  factory StompMoveModel.fromJson(Map<String, dynamic> json) =>
      _$StompMoveModelFromJson(json);

  Move toEntity() => GameMapper().convert(this);
}

@Freezed(
  copyWith: false,
  equal: false,
)
class StompGameInteractionModel with _$StompGameInteractionModel {
  const factory StompGameInteractionModel({
    @JsonKey(name: 'a') required GameInteractionModelAction action,
    @JsonKey(name: 'i') required GameInteractionModelInteraction interaction,
  }) = _StompGameInteractionModel;

  const StompGameInteractionModel._();

  factory StompGameInteractionModel.declineDraw() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory StompGameInteractionModel.cancelGame() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.CANCEL_GAME,
      );

  factory StompGameInteractionModel.declineRematch() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
        interaction: GameInteractionModelInteraction.REMATCH,
      );

  factory StompGameInteractionModel.declineRevertMove() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
        interaction: GameInteractionModelInteraction.REVERT_MOVE,
      );

  factory StompGameInteractionModel.acceptDraw() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory StompGameInteractionModel.acceptRematch() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.REMATCH,
      );

  factory StompGameInteractionModel.acceptRevertMove() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.REVERT_MOVE,
      );

  factory StompGameInteractionModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameInteractionModelFromJson(json);

  factory StompGameInteractionModel.giveUp() => const StompGameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.GIVE_UP,
      );

  factory StompGameInteractionModel.offerDraw() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory StompGameInteractionModel.offerRematch() =>
      const StompGameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.REMATCH,
      );

  factory StompGameInteractionModel.offerRevertMove() =>
      const StompGameInteractionModel(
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
class StompGameStateModel with _$StompGameStateModel {
  const factory StompGameStateModel({
    String? id,
    @JsonKey(name: 'f') String? fen,
    @JsonKey(name: 'bp') String? blackPlayerNickname,
    @JsonKey(name: 'c') GameStateModelSide? currentSide,
    @JsonKey(name: 'tl') GameModelTimeLimit? timeLimit,
    @JsonKey(name: 'lm') StompMoveModel? lastMove,
    @JsonKey(name: 'l') StompGameModel? lobby,
    @JsonKey(name: 'm') List<StompMoveModel>? moves,
    @JsonKey(name: 'on') String? offerNickname,
    @JsonKey(name: 's') GameStateModelStatus? status,
    @JsonKey(name: 'wt') int? whitePlayerTime,
    @JsonKey(name: 'bt') int? blackPlayerTime,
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
  }) = _StompGameStateModel;

  const StompGameStateModel._();

  factory StompGameStateModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameStateModelFromJson(json);

  GameState toEntity() => GameMapper().convert(this);
}

@AutoMappr(
  [
    MapType<StompGameStateModel, GameState>(
      fields: [
        Field('lobbyGame', from: 'lobby'),
        // Field('offererNickname', from: 'offerNickname'),
        Field('receivedAt', custom: GameMapper.getReceivedAt),
      ],
    ),
    MapType<StompMoveModel, Move>(
      fields: [
        Field('from', from: 'fromSquare'),
        Field('to', from: 'toSquare'),
      ],
    ),
    MapType<Move, StompMoveModel>(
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
