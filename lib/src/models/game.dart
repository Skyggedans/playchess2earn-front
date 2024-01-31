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
  START,
  PROGRESS,
  FINISH,
  OFFER_DRAW,
  DRAW,
  GIVE_UP,
  OFFER_REVERT_MOVE,
  CANCEL,
}

enum Piece {
  WHITE_PAWN,
  WHITE_KNIGHT,
  WHITE_BISHOP,
  WHITE_ROOK,
  WHITE_QUEEN,
  WHITE_KING,
  BLACK_PAWN,
  BLACK_KNIGHT,
  BLACK_BISHOP,
  BLACK_ROOK,
  BLACK_QUEEN,
  BLACK_KING,
  NONE,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class MoveModel with _$MoveModel {
  const factory MoveModel({
    required String fromSquare,
    required String toSquare,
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

  factory GameInteractionModel.fromJson(Map<String, dynamic> json) =>
      _$GameInteractionModelFromJson(json);

  factory GameInteractionModel.giveUp() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.GIVE_UP,
      );

  factory GameInteractionModel.cancelGame() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.CANCEL_GAME,
      );

  factory GameInteractionModel.offerDraw() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory GameInteractionModel.offerRevertMove() => const GameInteractionModel(
        action: GameInteractionModelAction.OFFER,
        interaction: GameInteractionModelInteraction.REVERT_MOVE,
      );

  factory GameInteractionModel.confirmDraw() => const GameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory GameInteractionModel.confirmRevertMove() =>
      const GameInteractionModel(
        action: GameInteractionModelAction.CONFIRM,
        interaction: GameInteractionModelInteraction.REVERT_MOVE,
      );

  factory GameInteractionModel.cancelDraw() => const GameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
        interaction: GameInteractionModelInteraction.DRAW,
      );

  factory GameInteractionModel.cancelRevertMove() => const GameInteractionModel(
        action: GameInteractionModelAction.CANCEL,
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
    String? blackPlayerNickname,
    GameStateModelSide? currentSide,
    String? fen,
    GameModelTime? gameTime,
    GameModel? lobby,
    List<MoveModel>? moves,
    String? offerNickname,
    GameStateModelStatus? status,
    int? timeWhitePlayer,
    int? timeBlackPlayer,
    int? time,
    int? timeIncrement,
    String? whitePlayerNickname,
    GameStateModelSide? winnerSide,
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
class GameMapper extends $GameMapper {}
