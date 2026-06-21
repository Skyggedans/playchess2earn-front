// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_analysis_model.freezed.dart';
part 'game_analysis_model.g.dart';

GameAnalysisModel deserializeGameAnalysisModel(Map<String, dynamic> json) =>
    GameAnalysisModel.fromJson(json);

@Freezed(copyWith: false, equal: false)
abstract class GameAnalysisModel with _$GameAnalysisModel {
  const factory GameAnalysisModel({
    required String status,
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
    required String side,
    String? san,
    String? uci,
    int? cp,
    int? mate,
    String? bestMove,
    @Default(0) int cpLoss,
    String? judgment,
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
