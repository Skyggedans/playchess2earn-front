// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'reputation.freezed.dart';
part 'reputation.g.dart';

/// Who decided a reputation change — mirrors the backend `ReputationSource`.
enum ReputationEventModelSource { AUTO, TRIBUNAL, SYSTEM }

/// The consequence band the backend derived — mirrors `ReputationBand`.
enum ReputationModelBand { EXCELLENT, GOOD, WARNING, RESTRICTED, SUSPENDED }

/// Wire model for the profile Reputation tab — mirrors the backend
/// `ReputationDto`.
@Freezed(copyWith: false, equal: false)
abstract class ReputationModel with _$ReputationModel {
  const factory ReputationModel({
    required int score,
    required ReputationModelBand band,
    required List<ReputationTrendPointModel> trend,
  }) = _ReputationModel;

  factory ReputationModel.fromJson(Map<String, dynamic> json) =>
      _$ReputationModelFromJson(json);
}

/// Wire model for one monthly point on the reputation trend — `at` is epoch ms.
@Freezed(copyWith: false, equal: false)
abstract class ReputationTrendPointModel with _$ReputationTrendPointModel {
  const factory ReputationTrendPointModel({
    required int at,
    required int score,
  }) = _ReputationTrendPointModel;

  factory ReputationTrendPointModel.fromJson(Map<String, dynamic> json) =>
      _$ReputationTrendPointModelFromJson(json);
}

/// Wire model for one row in the reputation history — mirrors the backend
/// `ReputationEventDto`. `createdAt` is epoch ms.
@Freezed(copyWith: false, equal: false)
abstract class ReputationEventModel with _$ReputationEventModel {
  const factory ReputationEventModel({
    required int id,
    required int delta,
    required String reason,
    required ReputationEventModelSource source,
    int? caseId,
    String? gameId,
    required int createdAt,
  }) = _ReputationEventModel;

  factory ReputationEventModel.fromJson(Map<String, dynamic> json) =>
      _$ReputationEventModelFromJson(json);
}
