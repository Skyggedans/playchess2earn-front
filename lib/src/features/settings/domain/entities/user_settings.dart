import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

part 'user_settings.freezed.dart';

/// Push/email delivery switches for one notification category.
@Freezed(toJson: false, fromJson: false)
abstract class ChannelPrefs with _$ChannelPrefs {
  const factory ChannelPrefs({required bool push, required bool email}) =
      _ChannelPrefs;
}

/// Per-category notification delivery preferences.
@Freezed(toJson: false, fromJson: false)
abstract class NotificationPrefs with _$NotificationPrefs {
  const factory NotificationPrefs({
    required ChannelPrefs yourMove,
    required ChannelPrefs friendChallenges,
    required ChannelPrefs friendsSocial,
    required ChannelPrefs tournamentStarting,
    required ChannelPrefs pairings,
    required ChannelPrefs stakeSettled,
    required ChannelPrefs depositsWithdrawals,
    required ChannelPrefs tribunal,
  }) = _NotificationPrefs;
}

/// The signed-in user's product settings: game preferences, privacy and
/// notification channels. Persisted server-side as one row per user; the
/// whole object is saved on every change (autosave).
@Freezed(toJson: false, fromJson: false)
abstract class UserSettings with _$UserSettings {
  const factory UserSettings({
    required bool premove,
    required bool autoQueen,
    required bool confirmResign,
    required bool moveSounds,

    /// Whether a new game starts with camera / screen recording armed. Set
    /// during the onboarding fair-play step and editable here; carried through
    /// every save because the settings PUT replaces the whole row.
    required bool recordCameraDefault,
    required bool recordScreenDefault,
    required ChessPieceSet pieceSet,
    required ChessBoardTheme boardTheme,
    required AudiencePolicy challengePolicy,
    required AudiencePolicy messagePolicy,
    required AudiencePolicy onlineVisibility,
    required bool showRatings,
    required NotificationPrefs notifications,
    required bool weeklyDigest,
  }) = _UserSettings;
}
