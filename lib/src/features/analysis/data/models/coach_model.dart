// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'coach_model.freezed.dart';
part 'coach_model.g.dart';

/// Wire value of a turn's speaker — the backend's `user` / `assistant`.
enum CoachTurnModelRole { user, assistant }

/// Wire value of an `event: error` — an answer abandoned part-way.
enum CoachFailureModelCode { COACH_REFUSED, COACH_FAILED }

/// The body of `POST /game/{gameId}/coach`.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class CoachRequestModel with _$CoachRequestModel {
  @JsonSerializable(explicitToJson: true, createFactory: false)
  const factory CoachRequestModel({
    @JsonKey(includeIfNull: false) int? round,
    @JsonKey(includeIfNull: false) int? ply,
    @JsonKey(includeIfNull: false) String? lang,
    required String question,
    @Default(<CoachTurnModel>[]) List<CoachTurnModel> history,
  }) = _CoachRequestModel;
}

@Freezed(copyWith: false, equal: false)
abstract class CoachTurnModel with _$CoachTurnModel {
  const factory CoachTurnModel({
    required CoachTurnModelRole role,
    required String text,
  }) = _CoachTurnModel;

  factory CoachTurnModel.fromJson(Map<String, dynamic> json) =>
      _$CoachTurnModelFromJson(json);
}

/// `event: delta` — more of the answer.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class CoachDeltaModel with _$CoachDeltaModel {
  const factory CoachDeltaModel({@Default('') String text}) = _CoachDeltaModel;

  factory CoachDeltaModel.fromJson(Map<String, dynamic> json) =>
      _$CoachDeltaModelFromJson(json);
}

/// `event: done` — the answer is complete.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class CoachDoneModel with _$CoachDoneModel {
  const factory CoachDoneModel({int? remainingFreeQuestions}) = _CoachDoneModel;

  factory CoachDoneModel.fromJson(Map<String, dynamic> json) =>
      _$CoachDoneModelFromJson(json);
}

/// `event: error` — the answer was abandoned and the question refunded.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class CoachFailureModel with _$CoachFailureModel {
  const factory CoachFailureModel({
    @JsonKey(unknownEnumValue: CoachFailureModelCode.COACH_FAILED)
    @Default(CoachFailureModelCode.COACH_FAILED)
    CoachFailureModelCode error,
    String? message,
    int? remainingFreeQuestions,
  }) = _CoachFailureModel;

  factory CoachFailureModel.fromJson(Map<String, dynamic> json) =>
      _$CoachFailureModelFromJson(json);
}

/// The JSON error body the server answers with before a stream starts.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class CoachErrorBodyModel with _$CoachErrorBodyModel {
  const factory CoachErrorBodyModel({String? message, String? error}) =
      _CoachErrorBodyModel;

  factory CoachErrorBodyModel.fromJson(Map<String, dynamic> json) =>
      _$CoachErrorBodyModelFromJson(json);
}
