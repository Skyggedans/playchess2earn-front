// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_analysis_model.freezed.dart';
part 'game_analysis_model.g.dart';

GameAnalysisModel deserializeGameAnalysisModel(Map<String, dynamic> json) =>
    GameAnalysisModel.fromJson(json);

/// Wire lifecycle value — mirrors the backend `GameAnalysisStatus`.
enum GameAnalysisModelStatus { PENDING, READY, FAILED }

/// Wire side value produced by the analysis engine (lowercase `white`/`black`).
enum MoveAnalysisModelSide { white, black }

/// Wire move-quality flag from the engine — `inaccuracy`/`mistake`/`blunder`,
/// or absent (decoded to null) for a sound move.
enum MoveAnalysisModelJudgment { inaccuracy, mistake, blunder }

@Freezed(copyWith: false, equal: false)
abstract class GameAnalysisModel with _$GameAnalysisModel {
  const factory GameAnalysisModel({
    required GameAnalysisModelStatus status,
    String? engine,
    int? depth,
    int? moveTimeMs,
    @Default([]) List<MoveAnalysisModel> moves,
    PlayerAccuracyModel? white,
    PlayerAccuracyModel? black,
  }) = _GameAnalysisModel;

  factory GameAnalysisModel.fromJson(Map<String, dynamic> json) =>
      _$GameAnalysisModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class MoveAnalysisModel with _$MoveAnalysisModel {
  const factory MoveAnalysisModel({
    required int ply,
    required MoveAnalysisModelSide side,
    String? san,
    String? uci,
    int? cp,
    int? mate,
    String? bestMove,

    /// The engine's line in the position before this ply, UCI, starting with
    /// [bestMove]; absent from a server or an analysis that has none.
    List<String>? pv,
    @Default(0) int cpLoss,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    MoveAnalysisModelJudgment? judgment,
    String? fen,
  }) = _MoveAnalysisModel;

  factory MoveAnalysisModel.fromJson(Map<String, dynamic> json) =>
      _$MoveAnalysisModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PlayerAccuracyModel with _$PlayerAccuracyModel {
  const factory PlayerAccuracyModel({
    @Default(100) double accuracy,
    @Default(0) int acpl,
    @Default(0) int inaccuracies,
    @Default(0) int mistakes,
    @Default(0) int blunders,
  }) = _PlayerAccuracyModel;

  factory PlayerAccuracyModel.fromJson(Map<String, dynamic> json) =>
      _$PlayerAccuracyModelFromJson(json);
}
