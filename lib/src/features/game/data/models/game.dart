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
  TIMEOUT_INSUFFICIENT_MATERIAL,
  CAPTURE_LOST,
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

    /// When the server took the move, in epoch milliseconds. Read, never
    /// sent: the client does not get to say when it moved.
    @JsonKey(name: 'tm', includeToJson: false) int? playedAtMs,

    /// The round the move is played in, as the last frame named it; left out
    /// when there is none to name. Only a sent move carries it — a frame
    /// names its round once, as its own `rn`.
    @JsonKey(name: 'rn', includeIfNull: false) int? roundNumber,
    @JsonKey(name: 'ev', includeToJson: false)
    StompPositionEvaluationModel? evaluation,
  }) = _StompMoveModel;

  factory StompMoveModel.fromJson(Map<String, dynamic> json) =>
      _$StompMoveModelFromJson(json);
}

/// A board command as it goes out on `/app/game/{id}/interaction`: what it is
/// (`a`, `i`), the round it was sent in (`rn`) and, on an answer, the offer it
/// answers (`oid`). The server refuses a command for a round the board has
/// left, and an answer naming another offer than the one standing — a late
/// copy is told from a fresh command that way. A key with nothing to name is
/// left out rather than sent as null.
@Freezed(copyWith: false, equal: false)
abstract class StompGameInteractionModel with _$StompGameInteractionModel {
  const factory StompGameInteractionModel({
    @JsonKey(name: 'a') required GameInteractionModelAction action,
    @JsonKey(name: 'i') required GameInteractionModelInteraction interaction,
    @JsonKey(name: 'oid', includeIfNull: false) String? offerId,
    @JsonKey(name: 'rn', includeIfNull: false) int? roundNumber,
  }) = _StompGameInteractionModel;

  const StompGameInteractionModel._();

  factory StompGameInteractionModel.declineDraw({
    String? offerId,
    int? round,
  }) => StompGameInteractionModel(
    action: .CANCEL,
    interaction: .DRAW,
    offerId: offerId,
    roundNumber: round,
  );

  factory StompGameInteractionModel.cancelGame({int? round}) =>
      StompGameInteractionModel(
        action: .CONFIRM,
        interaction: .CANCEL_GAME,
        roundNumber: round,
      );

  factory StompGameInteractionModel.declineRematch({
    String? offerId,
    int? round,
  }) => StompGameInteractionModel(
    action: .CANCEL,
    interaction: .REMATCH,
    offerId: offerId,
    roundNumber: round,
  );

  factory StompGameInteractionModel.declineRevertMove({
    String? offerId,
    int? round,
  }) => StompGameInteractionModel(
    action: .CANCEL,
    interaction: .REVERT_MOVE,
    offerId: offerId,
    roundNumber: round,
  );

  factory StompGameInteractionModel.acceptDraw({String? offerId, int? round}) =>
      StompGameInteractionModel(
        action: .CONFIRM,
        interaction: .DRAW,
        offerId: offerId,
        roundNumber: round,
      );

  factory StompGameInteractionModel.acceptRematch({
    String? offerId,
    int? round,
  }) => StompGameInteractionModel(
    action: .CONFIRM,
    interaction: .REMATCH,
    offerId: offerId,
    roundNumber: round,
  );

  factory StompGameInteractionModel.acceptRevertMove({
    String? offerId,
    int? round,
  }) => StompGameInteractionModel(
    action: .CONFIRM,
    interaction: .REVERT_MOVE,
    offerId: offerId,
    roundNumber: round,
  );

  factory StompGameInteractionModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameInteractionModelFromJson(json);

  factory StompGameInteractionModel.resign({int? round}) =>
      StompGameInteractionModel(
        action: .OFFER,
        interaction: .RESIGN,
        roundNumber: round,
      );

  factory StompGameInteractionModel.offerDraw({int? round}) =>
      StompGameInteractionModel(
        action: .OFFER,
        interaction: .DRAW,
        roundNumber: round,
      );

  /// How much time is a server constant — the command names no amount,
  /// deliberately.
  factory StompGameInteractionModel.addTime({int? round}) =>
      StompGameInteractionModel(
        action: .OFFER,
        interaction: .ADD_TIME,
        roundNumber: round,
      );

  factory StompGameInteractionModel.offerRematch({int? round}) =>
      StompGameInteractionModel(
        action: .OFFER,
        interaction: .REMATCH,
        roundNumber: round,
      );

  factory StompGameInteractionModel.offerRevertMove({int? round}) =>
      StompGameInteractionModel(
        action: .OFFER,
        interaction: .REVERT_MOVE,
        roundNumber: round,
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

    /// The standing offer's id, on every frame while the offer stands; an
    /// answer to the offer names it back.
    @JsonKey(name: 'oid') String? offerId,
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

    /// Which side the computer plays, on the live snapshot and the live page
    /// (EG-883). Spelled out rather than abbreviated, as the server sends
    /// them; absent for two humans.
    @JsonKey(name: 'whiteIsBot') @Default(false) bool whiteIsBot,
    @JsonKey(name: 'blackIsBot') @Default(false) bool blackIsBot,
  }) = _StompGameStateModel;

  factory StompGameStateModel.fromJson(Map<String, dynamic> json) =>
      _$StompGameStateModelFromJson(json);
}
