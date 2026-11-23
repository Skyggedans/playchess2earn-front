// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'analysis_unlock_model.freezed.dart';
part 'analysis_unlock_model.g.dart';

/// Wire model for `GET` and `POST /game/{gameId}/analysis/unlock` (EG-807).
@Freezed(copyWith: false, equal: false)
abstract class AnalysisUnlockModel with _$AnalysisUnlockModel {
  const factory AnalysisUnlockModel({
    required bool unlocked,
    required int questionsLeft,
    required int creditBalance,
    @Default(10) int questionsPerCredit,
  }) = _AnalysisUnlockModel;

  factory AnalysisUnlockModel.fromJson(Map<String, dynamic> json) =>
      _$AnalysisUnlockModelFromJson(json);
}

/// The body of `POST /game/{gameId}/analysis/unlock`.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class AnalysisUnlockRequestModel with _$AnalysisUnlockRequestModel {
  @JsonSerializable(createFactory: false)
  const factory AnalysisUnlockRequestModel({required int round}) =
      _AnalysisUnlockRequestModel;
}
