// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'profile_activity.freezed.dart';
part 'profile_activity.g.dart';

/// Mirrors the backend `ActivityKind`.
///
/// [UNKNOWN] is client-only, for the same reason the notification enum has one:
/// the server's list grows independently of app releases, and an unrecognised
/// value must drop one row rather than throw and take the whole feed down.
enum ProfileActivityModelKind {
  GAMES_PLAYED,
  TOURNAMENT_PRIZE,
  REFERRAL_BONUS,
  MISSION_REWARD,
  FAIRPLAY_REFUND,
  DEPOSIT,
  REPUTATION,
  UNKNOWN,
}

/// Wire model for one profile activity row — mirrors `ActivityEventDto`.
/// `at` is epoch ms; every money field is absent when the viewer may not see it.
@Freezed(copyWith: false, equal: false)
abstract class ProfileActivityModel with _$ProfileActivityModel {
  const factory ProfileActivityModel({
    required String id,
    @JsonKey(unknownEnumValue: ProfileActivityModelKind.UNKNOWN)
    required ProfileActivityModelKind kind,
    required int at,
    double? amountUsd,
    int? ratingDelta,
    int? reputationDelta,
    String? subjectName,
    ProfileActivityCountsModel? counts,
    String? targetId,
  }) = _ProfileActivityModel;

  factory ProfileActivityModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileActivityModelFromJson(json);
}

/// Wire model for the W/D/L breakdown behind a games-played row.
@Freezed(copyWith: false, equal: false)
abstract class ProfileActivityCountsModel with _$ProfileActivityCountsModel {
  const factory ProfileActivityCountsModel({
    required int games,
    required int wins,
    required int draws,
    required int losses,
    required GameModelSpeed speed,
  }) = _ProfileActivityCountsModel;

  factory ProfileActivityCountsModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileActivityCountsModelFromJson(json);
}

/// Wire model for `GET /user/{id}/earnings` — mirrors `UserEarningsDto`.
@Freezed(copyWith: false, equal: false)
abstract class UserEarningsModel with _$UserEarningsModel {
  const factory UserEarningsModel({
    required int userId,
    required double totalUsd,
    required String currency,
  }) = _UserEarningsModel;

  factory UserEarningsModel.fromJson(Map<String, dynamic> json) =>
      _$UserEarningsModelFromJson(json);
}
