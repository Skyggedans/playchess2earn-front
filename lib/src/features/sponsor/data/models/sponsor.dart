// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'sponsor.freezed.dart';
part 'sponsor.g.dart';

// Top-level (de)serializers required by retrofit's `parser: .FlutterCompute`.
SponsorProfileModel deserializeSponsorProfileModel(Map<String, dynamic> json) =>
    SponsorProfileModel.fromJson(json);

List<SponsorListingModel> deserializeSponsorListingModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorListingModel.fromJson).toList();

List<SponsorPackageModel> deserializeSponsorPackageModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorPackageModel.fromJson).toList();

/// Mirrors the backend `Speed`.
enum SponsorModelSpeed { BULLET, BLITZ, RAPID, CLASSICAL, UNKNOWN }

/// Mirrors the backend `SponsorCategoryPolicy`.
enum SponsorModelCategoryPolicy { ALLOWED, RESTRICTED, BLOCKED, UNKNOWN }

/// Mirrors the backend `SponsorStatus`.
enum SponsorModelStatus {
  DRAFT,
  PENDING_REVIEW,
  VERIFIED,
  RESTRICTED,
  REJECTED,
  CLOSED,
  UNKNOWN,
}

/// Mirrors the backend `SponsorRole`.
enum SponsorModelRole { OWNER, MANAGER, FINANCE, ANALYST, UNKNOWN }

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorCompanyModel with _$SponsorCompanyModel {
  const factory SponsorCompanyModel({
    String? legalName,
    required String industry,
    String? headquarters,
    String? website,
    @Default(false) bool verified,
  }) = _SponsorCompanyModel;

  factory SponsorCompanyModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorCompanyModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPerkModel with _$SponsorPerkModel {
  const factory SponsorPerkModel({
    required String code,
    String? description,
    int? validUntil,
  }) = _SponsorPerkModel;

  factory SponsorPerkModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPerkModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorStatsModel with _$SponsorStatsModel {
  const factory SponsorStatsModel({
    @Default(0) double addedToPrizePools,
    @Default(0) int tournamentsSponsored,
    @Default(0) int playersReached,
    @Default(0) double biggestPrizePool,
  }) = _SponsorStatsModel;

  factory SponsorStatsModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorStatsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorEventModel with _$SponsorEventModel {
  const factory SponsorEventModel({
    required String id,
    required String name,
    required String slug,
    @JsonKey(unknownEnumValue: SponsorModelSpeed.UNKNOWN)
    required SponsorModelSpeed speed,
    @Default(0) int timeBaseMs,
    @Default(0) int timeIncrementMs,
    required int startsAt,
    @Default(0) int players,
    @Default(0) double pool,
    @Default(0) double sponsorBoost,
    String? winnerNickname,
  }) = _SponsorEventModel;

  factory SponsorEventModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorEventModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPersonModel with _$SponsorPersonModel {
  const factory SponsorPersonModel({
    required String nickname,
    String? avatarUrl,
    required String role,
  }) = _SponsorPersonModel;

  factory SponsorPersonModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPersonModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorProfileModel with _$SponsorProfileModel {
  const factory SponsorProfileModel({
    required String slug,
    required String name,
    String? about,
    String? logoUrl,
    String? accent,
    @Default(false) bool verified,
    @Default('') String categoryLabel,
    int? sponsorSince,
    required SponsorCompanyModel company,
    SponsorPerkModel? perk,
    required SponsorStatsModel stats,
    @Default(<SponsorEventModel>[]) List<SponsorEventModel> live,
    @Default(<SponsorEventModel>[]) List<SponsorEventModel> upcoming,
    @Default(<SponsorEventModel>[]) List<SponsorEventModel> past,
    @Default(0) int totalTournaments,
    SponsorPersonModel? person,
  }) = _SponsorProfileModel;

  factory SponsorProfileModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorProfileModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorListingModel with _$SponsorListingModel {
  const factory SponsorListingModel({
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    @Default('') String categoryLabel,
  }) = _SponsorListingModel;

  factory SponsorListingModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorListingModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPackageModel with _$SponsorPackageModel {
  const factory SponsorPackageModel({
    required String id,
    required String name,
    double? fromUsd,
    String? per,
    @Default(false) bool featured,
    @Default(false) bool selfServe,
    @Default(<String>[]) List<String> features,
  }) = _SponsorPackageModel;

  factory SponsorPackageModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPackageModelFromJson(json);
}
