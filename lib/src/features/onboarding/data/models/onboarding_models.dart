import 'package:freezed_annotation/freezed_annotation.dart';

part 'onboarding_models.freezed.dart';
part 'onboarding_models.g.dart';

OnboardingStateModel deserializeOnboardingStateModel(
  Map<String, dynamic> json,
) => OnboardingStateModel.fromJson(json);

LinkedAccountModel deserializeLinkedAccountModel(Map<String, dynamic> json) =>
    LinkedAccountModel.fromJson(json);

LichessStartResponseModel deserializeLichessStartResponseModel(
  Map<String, dynamic> json,
) => LichessStartResponseModel.fromJson(json);

ChessComChallengeModel deserializeChessComChallengeModel(
  Map<String, dynamic> json,
) => ChessComChallengeModel.fromJson(json);

ChessComVerifyModel deserializeChessComVerifyModel(Map<String, dynamic> json) =>
    ChessComVerifyModel.fromJson(json);

Map<String, dynamic> serializeLichessStartRequest(LichessStartRequest value) =>
    value.toJson();

Map<String, dynamic> serializeLichessCompleteRequest(
  LichessCompleteRequest value,
) => value.toJson();

Map<String, dynamic> serializeChessComStartRequest(
  ChessComStartRequest value,
) => value.toJson();

Map<String, dynamic> serializeOnboardingCompleteRequest(
  OnboardingCompleteRequest value,
) => value.toJson();

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class LinkedAccountModel with _$LinkedAccountModel {
  const factory LinkedAccountModel({
    required String platform,
    required String username,
    required bool verified,
    int? bullet,
    int? blitz,
    int? rapid,
    int? classical,
    int? seedPreview,
    String? seedSpeed,
  }) = _LinkedAccountModel;

  factory LinkedAccountModel.fromJson(Map<String, dynamic> json) =>
      _$LinkedAccountModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class OnboardingStateModel with _$OnboardingStateModel {
  const factory OnboardingStateModel({
    required bool completed,
    @Default(<LinkedAccountModel>[]) List<LinkedAccountModel> links,

    /// The platform's cut of a decisive staked game, in basis points; absent
    /// from a server older than EG-769.
    int? settlementRakeBps,
  }) = _OnboardingStateModel;

  factory OnboardingStateModel.fromJson(Map<String, dynamic> json) =>
      _$OnboardingStateModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class LichessStartResponseModel with _$LichessStartResponseModel {
  const factory LichessStartResponseModel({
    required String authorizeUrl,
    required String state,
  }) = _LichessStartResponseModel;

  factory LichessStartResponseModel.fromJson(Map<String, dynamic> json) =>
      _$LichessStartResponseModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ChessComChallengeModel with _$ChessComChallengeModel {
  const factory ChessComChallengeModel({
    required String username,
    required String token,
    required String instructions,
  }) = _ChessComChallengeModel;

  factory ChessComChallengeModel.fromJson(Map<String, dynamic> json) =>
      _$ChessComChallengeModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ChessComVerifyModel with _$ChessComVerifyModel {
  const factory ChessComVerifyModel({
    required bool verified,
    LinkedAccountModel? account,
  }) = _ChessComVerifyModel;

  factory ChessComVerifyModel.fromJson(Map<String, dynamic> json) =>
      _$ChessComVerifyModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class LichessStartRequest with _$LichessStartRequest {
  const factory LichessStartRequest({required String redirectUri}) =
      _LichessStartRequest;
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class LichessCompleteRequest with _$LichessCompleteRequest {
  const factory LichessCompleteRequest({
    required String code,
    required String state,
  }) = _LichessCompleteRequest;
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ChessComStartRequest with _$ChessComStartRequest {
  const factory ChessComStartRequest({required String username}) =
      _ChessComStartRequest;
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class OnboardingCompleteRequest with _$OnboardingCompleteRequest {
  const factory OnboardingCompleteRequest({String? selfAssessedLevel}) =
      _OnboardingCompleteRequest;
}
