// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'analysis_credits.freezed.dart';
part 'analysis_credits.g.dart';

/// One credit pack on sale — an element of `GET /analysis/credits`.
@Freezed(copyWith: false, equal: false)
abstract class AnalysisCreditPackModel with _$AnalysisCreditPackModel {
  const factory AnalysisCreditPackModel({
    required String id,
    required int credits,
    required double priceUsd,
  }) = _AnalysisCreditPackModel;

  factory AnalysisCreditPackModel.fromJson(Map<String, dynamic> json) =>
      _$AnalysisCreditPackModelFromJson(json);
}

/// Wire model for `GET /analysis/credits` (EG-807).
@Freezed(copyWith: false, equal: false)
abstract class AnalysisCreditsModel with _$AnalysisCreditsModel {
  const factory AnalysisCreditsModel({
    required int balance,
    @Default(10) int questionsPerCredit,
    @Default(<AnalysisCreditPackModel>[]) List<AnalysisCreditPackModel> packs,
  }) = _AnalysisCreditsModel;

  factory AnalysisCreditsModel.fromJson(Map<String, dynamic> json) =>
      _$AnalysisCreditsModelFromJson(json);
}

/// The body of `POST /analysis/credits/purchase`.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class AnalysisCreditPurchaseRequestModel
    with _$AnalysisCreditPurchaseRequestModel {
  @JsonSerializable(createFactory: false)
  const factory AnalysisCreditPurchaseRequestModel({
    required String packId,
    required String idempotencyKey,
  }) = _AnalysisCreditPurchaseRequestModel;
}

/// Wire model for the answer to `POST /analysis/credits/purchase`.
@Freezed(copyWith: false, equal: false)
abstract class AnalysisCreditPurchaseModel with _$AnalysisCreditPurchaseModel {
  const factory AnalysisCreditPurchaseModel({
    required int balance,
    required int credits,
    required double priceUsd,
    required double availableUsd,
    @Default(false) bool replayed,
  }) = _AnalysisCreditPurchaseModel;

  factory AnalysisCreditPurchaseModel.fromJson(Map<String, dynamic> json) =>
      _$AnalysisCreditPurchaseModelFromJson(json);
}
