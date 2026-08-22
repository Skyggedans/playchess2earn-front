// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'responsible.freezed.dart';
part 'responsible.g.dart';

// Top-level (de)serializers required by retrofit's `parser: .FlutterCompute`.
ResponsibleStatusModel deserializeResponsibleStatusModel(
  Map<String, dynamic> json,
) => ResponsibleStatusModel.fromJson(json);

ResponsibleSessionPulseModel deserializeResponsibleSessionPulseModel(
  Map<String, dynamic> json,
) => ResponsibleSessionPulseModel.fromJson(json);

Map<String, dynamic> serializeResponsibleLimitUpdateRequest(
  ResponsibleLimitUpdateRequest value,
) => value.toJson();

Map<String, dynamic> serializeResponsibleRealityCheckRequest(
  ResponsibleRealityCheckRequest value,
) => value.toJson();

Map<String, dynamic> serializeResponsibleBreakCreateRequest(
  ResponsibleBreakCreateRequest value,
) => value.toJson();

/// Mirrors the backend `ResponsibleLimitField`.
enum ResponsibleModelLimitField {
  DEPOSIT_DAILY,
  DEPOSIT_WEEKLY,
  DEPOSIT_MONTHLY,
  STAKE_PER_GAME,
  LOSS_DAILY,
  LOSS_WEEKLY,
  UNKNOWN,
}

/// Mirrors the backend `ResponsibleBreakKind`.
enum ResponsibleModelBreakKind { TIMEOUT, SELF_EXCLUSION, UNKNOWN }

/// Mirrors the backend `ResponsibleBreakPayoutState`.
enum ResponsibleModelPayoutState {
  PENDING,
  FILED,
  NO_DESTINATION,
  BELOW_MINIMUM,
  NOTHING_TO_PAY,
  UNKNOWN,
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ResponsiblePendingRaiseModel
    with _$ResponsiblePendingRaiseModel {
  const factory ResponsiblePendingRaiseModel({
    double? toUsd,
    required int effectiveAt,
  }) = _ResponsiblePendingRaiseModel;

  factory ResponsiblePendingRaiseModel.fromJson(Map<String, dynamic> json) =>
      _$ResponsiblePendingRaiseModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ResponsibleLimitModel with _$ResponsibleLimitModel {
  const factory ResponsibleLimitModel({
    @JsonKey(unknownEnumValue: ResponsibleModelLimitField.UNKNOWN)
    required ResponsibleModelLimitField field,
    double? capUsd,
    double? usedUsd,
    double? remainingUsd,
    int? resetsAt,
    int? setAt,
    ResponsiblePendingRaiseModel? pending,
    @Default(<double?>[]) List<double?> options,
  }) = _ResponsibleLimitModel;

  factory ResponsibleLimitModel.fromJson(Map<String, dynamic> json) =>
      _$ResponsibleLimitModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ResponsibleBreakModel with _$ResponsibleBreakModel {
  const factory ResponsibleBreakModel({
    @JsonKey(unknownEnumValue: ResponsibleModelBreakKind.UNKNOWN)
    required ResponsibleModelBreakKind kind,
    required int startedAt,
    int? endsAt,
    int? reopenableFrom,
    int? reopenRequestedAt,
    int? reopenEffectiveAt,
    @JsonKey(unknownEnumValue: ResponsibleModelPayoutState.UNKNOWN)
    ResponsibleModelPayoutState? payoutState,
    double? payoutAmountUsd,
    int? payoutWithdrawalId,
  }) = _ResponsibleBreakModel;

  factory ResponsibleBreakModel.fromJson(Map<String, dynamic> json) =>
      _$ResponsibleBreakModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ResponsibleStatusModel with _$ResponsibleStatusModel {
  const factory ResponsibleStatusModel({
    @Default(<ResponsibleLimitModel>[]) List<ResponsibleLimitModel> limits,
    int? realityCheckMinutes,
    @Default(<int>[]) List<int> realityCheckOptions,
    @Default(<int>[]) List<int> timeoutDays,
    @Default(<int>[]) List<int> selfExclusionMonths,
    ResponsibleBreakModel? activeBreak,
    @Default(false) bool lossLimitsAdvisory,

    /// A per-game ceiling the PLATFORM imposes because of the account's
    /// reputation band, or null when none applies. Beside the limits rather
    /// than among them: the player cannot move this one.
    double? platformStakeCapUsd,
  }) = _ResponsibleStatusModel;

  factory ResponsibleStatusModel.fromJson(Map<String, dynamic> json) =>
      _$ResponsibleStatusModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ResponsibleSessionPulseModel
    with _$ResponsibleSessionPulseModel {
  const factory ResponsibleSessionPulseModel({
    required int sinceEpochMs,
    required int moneyGames,
    required double netResultUsd,
  }) = _ResponsibleSessionPulseModel;

  factory ResponsibleSessionPulseModel.fromJson(Map<String, dynamic> json) =>
      _$ResponsibleSessionPulseModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ResponsibleLimitUpdateRequest
    with _$ResponsibleLimitUpdateRequest {
  const factory ResponsibleLimitUpdateRequest({
    required String field,

    /// Omitted for "No limit", which is a value, not an absence.
    double? capUsd,
  }) = _ResponsibleLimitUpdateRequest;
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ResponsibleRealityCheckRequest
    with _$ResponsibleRealityCheckRequest {
  const factory ResponsibleRealityCheckRequest({int? minutes}) =
      _ResponsibleRealityCheckRequest;
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ResponsibleBreakCreateRequest
    with _$ResponsibleBreakCreateRequest {
  const factory ResponsibleBreakCreateRequest({
    required String kind,
    int? days,
    int? months,
  }) = _ResponsibleBreakCreateRequest;
}
