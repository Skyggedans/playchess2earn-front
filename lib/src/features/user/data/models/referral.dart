// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'referral.freezed.dart';
part 'referral.g.dart';

/// Mirrors the backend `ReferralStatus`.
enum ReferralInviteModelStatus { JOINED, ACTIVE }

/// Mirrors the backend `ReferralAccrualState`.
enum ReferralHistoryEntryModelState { PAID, CLEARING }

/// Mirrors the backend `LeaderboardPrivacy`.
enum ReferralModelLeaderboardPrivacy { OPTED, ANON, HIDDEN }

/// Wire model for `GET /user/@me/referrals` — mirrors the backend
/// `ReferralSummaryDto`.
@Freezed(copyWith: false, equal: false)
abstract class ReferralSummaryModel with _$ReferralSummaryModel {
  const factory ReferralSummaryModel({
    required String code,
    required String link,
    required double referrerReward,
    required double friendBonus,
    required int invitedCount,
    required int joinedCount,
    required int activeCount,
    required double available,
    required double clearing,
    required double earnedTotal,
    required ReferralModelLeaderboardPrivacy leaderboardPrivacy,
  }) = _ReferralSummaryModel;

  factory ReferralSummaryModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralSummaryModelFromJson(json);
}

/// `joinedAt` is epoch millis on the wire.
@Freezed(copyWith: false, equal: false)
abstract class ReferralInviteModel with _$ReferralInviteModel {
  const factory ReferralInviteModel({
    required String nickname,
    required int joinedAt,
    required ReferralInviteModelStatus status,
    double? reward,
  }) = _ReferralInviteModel;

  factory ReferralInviteModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralInviteModelFromJson(json);
}

/// `at` is epoch millis on the wire.
@Freezed(copyWith: false, equal: false)
abstract class ReferralHistoryEntryModel with _$ReferralHistoryEntryModel {
  const factory ReferralHistoryEntryModel({
    required String nickname,
    required double amount,
    required ReferralHistoryEntryModelState state,
    required int at,
  }) = _ReferralHistoryEntryModel;

  factory ReferralHistoryEntryModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralHistoryEntryModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ReferralLeaderboardEntryModel
    with _$ReferralLeaderboardEntryModel {
  const factory ReferralLeaderboardEntryModel({
    required int rank,
    String? nickname,
    String? region,
    required int activeCount,
    required double earned,
    required bool isMe,
  }) = _ReferralLeaderboardEntryModel;

  factory ReferralLeaderboardEntryModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralLeaderboardEntryModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ReferralLeaderboardModel with _$ReferralLeaderboardModel {
  const factory ReferralLeaderboardModel({
    required List<ReferralLeaderboardEntryModel> entries,
    required ReferralModelLeaderboardPrivacy privacy,
    ReferralLeaderboardEntryModel? me,
  }) = _ReferralLeaderboardModel;

  factory ReferralLeaderboardModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralLeaderboardModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ReferralPreviewModel with _$ReferralPreviewModel {
  const factory ReferralPreviewModel({
    required String code,
    required String referrerNickname,
    required double friendBonus,
  }) = _ReferralPreviewModel;

  factory ReferralPreviewModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralPreviewModelFromJson(json);
}

/// Request body for `POST /referral/claim`.
@Freezed(copyWith: false, equal: false)
abstract class ReferralClaimModel with _$ReferralClaimModel {
  const factory ReferralClaimModel({required String code}) =
      _ReferralClaimModel;

  factory ReferralClaimModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralClaimModelFromJson(json);
}

/// Request body for `PUT /user/@me/referrals/privacy`.
@Freezed(copyWith: false, equal: false)
abstract class ReferralPrivacyModel with _$ReferralPrivacyModel {
  const factory ReferralPrivacyModel({
    required ReferralModelLeaderboardPrivacy leaderboardPrivacy,
  }) = _ReferralPrivacyModel;

  factory ReferralPrivacyModel.fromJson(Map<String, dynamic> json) =>
      _$ReferralPrivacyModelFromJson(json);
}
