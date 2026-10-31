import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';

/// One category's channels: push on, email off.
const _channel = ChannelPrefs(push: true, email: false);

/// A notification matrix with every category on push and off email. The shape
/// a test needs, not a meaningful default — a test that cares about one cell
/// sets that cell.
const notificationPrefsFixture = NotificationPrefs(
  yourMove: _channel,
  friendChallenges: _channel,
  friendsSocial: _channel,
  tournamentStarting: _channel,
  pairings: _channel,
  stakeSettled: _channel,
  depositsWithdrawals: _channel,
  tribunal: _channel,
);

/// The settings row a test starts from, matching the server's own defaults
/// (`UserSettings.kt`) wherever the back has an opinion — so a test that flips
/// one field is flipping it away from what a real account holds.
const userSettingsFixture = UserSettings(
  premove: true,
  autoQueen: false,
  confirmResign: true,
  moveSounds: true,
  isShownToSpectators: false,
  pieceSet: .cburnett,
  boardTheme: .brown,
  challengePolicy: .everyone,
  messagePolicy: .friends,
  onlineVisibility: .friends,
  showRatings: true,
  notifications: notificationPrefsFixture,
  weeklyDigest: false,
);

/// A settings repository that serves one stored row and accepts every write,
/// keeping what it was asked to persist.
///
/// Only the repository boundary is stubbed: the real use cases and the real
/// `UserSettingsNotifier` still run above it, so a field dropped anywhere
/// between a control and the wire shows up in [saved].
class StubSettingsRepository implements SettingsRepository {
  StubSettingsRepository([this._stored = userSettingsFixture]);

  final UserSettings _stored;

  /// Every settings object a control asked to persist, in order.
  final List<UserSettings> saved = [];

  @override
  Future<UserSettings> get() async => _stored;

  @override
  Future<UserSettings> update(UserSettings settings) async {
    saved.add(settings);

    return settings;
  }
}
