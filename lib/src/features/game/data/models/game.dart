// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'game.freezed.dart';
part 'game.g.dart';

StompGameModel deserializeStompGameStateModel(Map<String, dynamic> json) =>
    StompGameModel.fromJson(json);

enum GameInteractionModelAction { OFFER, CONFIRM, CANCEL }

enum GameInteractionModelInteraction {
  DRAW,
  RESIGN,
  REVERT_MOVE,
  CANCEL_GAME,
  REMATCH,
  ADD_TIME,
}

enum GameMoveStatus { MOVE, REVERT_MOVE }

enum GameStateModelSide { WHITE, BLACK }

enum GameStateModelConclusionReason {
  CHECKMATE,
  RESIGNATION,
  TIMEOUT,
  DISCONNECT,
  AGREEMENT,
  STALEMATE,
  FIFTY_MOVE,
  INSUFFICIENT_MATERIAL,
  ABORTED,
  NO_FIRST_MOVE,
}

enum GameStateModelStatus {
  CANCEL,
  DRAW,
  FINISH,
  FORFEIT,
  OFFER_DRAW,
  OFFER_REMATCH,
  OFFER_REVERT_MOVE,
  PROGRESS,
  RESIGN,
  REVERT_MOVE,
  START,
  TIMEOUT,
  WAITING_FOR_OPPONENT,
}

@Freezed(copyWith: false, equal: false, fromJson: true, toJson: false)
abstract class StompPositionEvaluationModel
    with _$StompPositionEvaluationModel {
  const factory StompPositionEvaluationModel({
    int? cp,
    int? mate,
    int? depth,
    String? bestMove,
    String? engine,
  }) = _StompPositionEvaluationModel;

  factory StompPositionEvaluationModel.fromJson(Map<String, dynamic> json) =>
      _$StompPositionEvaluationModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class StompMoveModel with _$StompMoveModel {
  const factory StompMoveModel({
    @JsonKey(name: 'f') String? fromSquare,
    @JsonKey(name: 't') String? toSquare,
    @JsonKey(name: 'u') String? uci,
    @JsonKey(name: 's') String? san,
    @JsonKey(name: 'p') String? promotion,
    @JsonKey(name: 'd') bool? isDrop,
    @JsonKey(name: 'n') int? number,
    @JsonKey(name: 'ev', includeToJson: false)
    StompPositionEvaluationModel? evaluation,
  }) = _StompMoveModel;

  factory StompMoveModel.fromJson(Map<String, dynamic> json) =>
      _$StompMoveModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class StompGameInteractionModel with _$StompGameInteractionModel {
  const factory StompGameInteractionModel({
    @JsonKey(name: 'a') required GameInteractionModelAction action,
    @JsonKey(name: 'i') required GameInteractionModelInteraction interaction,
  }) = _StompGameInteractionModel;

  const StompGameInteractionModel._();

  factory StompGameInteractionModel.declineDraw() =>
      const StompGameInteractionModel(action: .CANCEL, interaction: .DRAW);

  factory StompGameInteractionModel.cancelGame() =>
      const StompGameInteractionModel(
        action: .CONFIRM,
        interaction: .CANCEL_GAME,
      );

  factory StompGameInteractionModel.declineRematch() =>
      const StompGameInteractionModel(action: .CANCEL, interaction: .REMATCH);

  factory StompGameInteractionModel.declineRevertMove() =>
      const StompGameInteractionModel(
        action: .CANCEL,
        interaction: .REVERT_MOVE,
      );

  factory StompGameInteractionModel.acceptDraw() =>
      const StompGameInteractionModel(action: .CONFIRM, interaction: .DRAW);

  factory StompGameInteractionModel.acceptRematch() =>
      const StompGameInteractionModel(action: .CONFIRM, interaction: .REMATCH);

  factory StompGameInteractionModel.acceptRevertMove() =>
      const StompGameInteractionModel(
        action: .CONFIRM,
        interaction: .REVERT_MOVE,
      );

  factory StompGameInteractionModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameInteractionModelFromJson(json);

  factory StompGameInteractionModel.resign() =>
      const StompGameInteractionModel(action: .OFFER, interaction: .RESIGN);

  factory StompGameInteractionModel.offerDraw() =>
      const StompGameInteractionModel(action: .OFFER, interaction: .DRAW);

  /// How much time is a server constant — the frame carries an action and an
  /// interaction and nothing else, deliberately.
  factory StompGameInteractionModel.addTime() =>
      const StompGameInteractionModel(action: .OFFER, interaction: .ADD_TIME);

  factory StompGameInteractionModel.offerRematch() =>
      const StompGameInteractionModel(action: .OFFER, interaction: .REMATCH);

  factory StompGameInteractionModel.offerRevertMove() =>
      const StompGameInteractionModel(
        action: .OFFER,
        interaction: .REVERT_MOVE,
      );
}

@Freezed(copyWith: false, equal: false, fromJson: true, toJson: false)
abstract class StompGameStateModel with _$StompGameStateModel {
  const factory StompGameStateModel({
    String? id,
    @JsonKey(name: 'f') String? fen,
    // The position the round started from, on a snapshot; a round from
    // before the server recorded it sends none.
    @JsonKey(name: 'sf') String? startFen,
    @JsonKey(name: 'bp') String? blackPlayerNickname,
    @JsonKey(name: 'c') GameStateModelSide? currentSide,
    @JsonKey(name: 'tl') GameModelTimeLimit? timeLimit,
    @JsonKey(name: 'lm') StompMoveModel? lastMove,
    @JsonKey(name: 'l') StompGameModel? lobby,
    @JsonKey(name: 'm') List<StompMoveModel>? moves,
    @JsonKey(name: 'on') String? offerNickname,
    // A status this build does not know is no status, not a lost frame.
    @JsonKey(name: 's', unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    GameStateModelStatus? status,
    @JsonKey(name: 'wt') int? whitePlayerTime,
    @JsonKey(name: 'bt') int? blackPlayerTime,
    @JsonKey(name: 't') int? time,
    @JsonKey(name: 'ti') int? timeIncrement,
    @JsonKey(name: 'wp') String? whitePlayerNickname,
    @JsonKey(name: 'w') GameStateModelSide? winnerSide,
    @JsonKey(name: 'rn') @Default(0) int currentRoundNumber,
    @JsonKey(name: 'hm') @Default(0) int halfMoves,
    @JsonKey(name: 'fm') @Default(1) int fullMoves,
    @JsonKey(name: 'bs') int? blackPlayerScore,
    @JsonKey(name: 'ws') int? whitePlayerScore,
    @JsonKey(name: 'ro') @Default(false) bool rematchOffered,
    @JsonKey(name: 'ev') StompPositionEvaluationModel? evaluation,
    @JsonKey(name: 'wrd') int? whiteRatingDelta,
    @JsonKey(name: 'brd') int? blackRatingDelta,
    @JsonKey(name: 'stk') double? stakeAmount,
    @JsonKey(name: 'rk') double? rakeAmount,
    @JsonKey(name: 'stl') bool? isSettled,
    @JsonKey(name: 'dg') int? disconnectGraceSeconds,
    @JsonKey(name: 'rkb') int? settlementRakeBps,

    /// When the first move now due must be made by, epoch ms, and each
    /// side's window for it in seconds. A round with a clock carries both
    /// until both sides have moved.
    @JsonKey(name: 'fmd') int? firstMoveDueAt,
    @JsonKey(name: 'fmw') int? firstMoveSeconds,

    /// Who ended the game by choosing to, and which rule ended it. Both arrive
    /// with the result and are absent on every frame before it. A reason this
    /// build does not know is no reason, not a lost frame: the result frame of
    /// an ending added after this build still has to land.
    @JsonKey(name: 'cb') String? concludedBy,
    @JsonKey(name: 'cr', unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    GameStateModelConclusionReason? conclusionReason,

    /// How many people have this board open, guests included. Only the live
    /// snapshot carries it — elsewhere the key is absent rather than zero.
    @JsonKey(name: 'vw') int? viewers,
  }) = _StompGameStateModel;

  factory StompGameStateModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameStateModelFromJson(json);
}
