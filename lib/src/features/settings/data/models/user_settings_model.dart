// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_settings_model.freezed.dart';
part 'user_settings_model.g.dart';

Map<String, dynamic> serializeUserSettingsModel(UserSettingsModel value) =>
    value.toJson();

UserSettingsModel deserializeUserSettingsModel(Map<String, dynamic> json) =>
    UserSettingsModel.fromJson(json);

/// Wire values of the settings enums, mirroring the backend. Piece set and
/// board theme are free-form chessground keys, so they travel as plain strings.
enum SettingsModelAudiencePolicy { EVERYONE, FRIENDS, NOBODY }

@Freezed(copyWith: false, equal: false)
abstract class ChannelPrefsModel with _$ChannelPrefsModel {
  const factory ChannelPrefsModel({required bool push, required bool email}) =
      _ChannelPrefsModel;

  factory ChannelPrefsModel.fromJson(Map<String, dynamic> json) =>
      _$ChannelPrefsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class NotificationPrefsModel with _$NotificationPrefsModel {
  const factory NotificationPrefsModel({
    required ChannelPrefsModel yourMove,
    required ChannelPrefsModel friendChallenges,
    required ChannelPrefsModel friendsSocial,
    required ChannelPrefsModel tournamentStarting,
    required ChannelPrefsModel pairings,
    required ChannelPrefsModel stakeSettled,
    required ChannelPrefsModel depositsWithdrawals,
    required ChannelPrefsModel tribunal,
  }) = _NotificationPrefsModel;

  factory NotificationPrefsModel.fromJson(Map<String, dynamic> json) =>
      _$NotificationPrefsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class UserSettingsModel with _$UserSettingsModel {
  const factory UserSettingsModel({
    required bool premove,
    required bool autoQueen,
    required bool confirmResign,
    required bool moveSounds,
    // Absent from an answer the server sent before it had the field: hidden.
    @JsonKey(name: 'showToSpectators') @Default(false) bool isShownToSpectators,
    // EG-815. Sent back on every save: the server defaults a missing field to
    // off, so dropping it would reset the player's choice with each autosave.
    @JsonKey(name: 'showInPromoWinners')
    @Default(false)
    bool isShownInPromoWinners,
    required String pieceSet,
    required String boardTheme,
    required SettingsModelAudiencePolicy challengePolicy,
    required SettingsModelAudiencePolicy messagePolicy,
    required SettingsModelAudiencePolicy onlineVisibility,
    required bool showRatings,
    required NotificationPrefsModel notifications,
    required bool weeklyDigest,
  }) = _UserSettingsModel;

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) =>
      _$UserSettingsModelFromJson(json);
}
