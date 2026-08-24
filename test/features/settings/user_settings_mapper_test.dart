import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/settings/data/mappers/settings_mapper.dart';
import 'package:playchess2earn/src/features/settings/data/models/user_settings_model.dart';

ChannelPrefsModel _ch(bool push, bool email) =>
    ChannelPrefsModel(push: push, email: email);

UserSettingsModel _model({
  required ChannelPrefsModel friendsSocial,
  bool recordCameraDefault = false,
  bool recordScreenDefault = false,
}) => UserSettingsModel(
  premove: true,
  autoQueen: false,
  confirmResign: true,
  moveSounds: true,
  recordCameraDefault: recordCameraDefault,
  recordScreenDefault: recordScreenDefault,
  pieceSet: 'cburnett',
  boardTheme: 'brown',
  challengePolicy: .EVERYONE,
  messagePolicy: .FRIENDS,
  onlineVisibility: .FRIENDS,
  showRatings: true,
  notifications: NotificationPrefsModel(
    yourMove: _ch(true, false),
    friendChallenges: _ch(true, false),
    friendsSocial: friendsSocial,
    tournamentStarting: _ch(true, true),
    pairings: _ch(true, false),
    stakeSettled: _ch(true, true),
    depositsWithdrawals: _ch(true, true),
    tribunal: _ch(true, true),
  ),
  weeklyDigest: false,
);

void main() {
  test('friendsSocial channels round-trip through the settings mapper', () {
    final entity = userSettingsModelToUserSettings(
      _model(friendsSocial: _ch(false, true)),
    );

    expect(entity.notifications.friendsSocial.push, isFalse);
    expect(entity.notifications.friendsSocial.email, isTrue);
    // The new category lands in its own slot, not swapped with a neighbour.
    expect(entity.notifications.friendChallenges.push, isTrue);
    expect(entity.notifications.friendChallenges.email, isFalse);

    final back = userSettingsToUserSettingsModel(entity);

    expect(back.notifications.friendsSocial.push, isFalse);
    expect(back.notifications.friendsSocial.email, isTrue);
  });

  // The settings PUT is a full replace and the server defaults both recording
  // flags to false, so a mapper that drops them on the way out revokes the
  // consent taken during onboarding on the next unrelated toggle.
  test('recording defaults survive the round-trip in both directions', () {
    final entity = userSettingsModelToUserSettings(
      _model(
        friendsSocial: _ch(true, true),
        recordCameraDefault: true,
        recordScreenDefault: true,
      ),
    );

    expect(entity.recordCameraDefault, isTrue);
    expect(entity.recordScreenDefault, isTrue);

    final back = userSettingsToUserSettingsModel(entity);

    expect(back.recordCameraDefault, isTrue);
    expect(back.recordScreenDefault, isTrue);
  });

  test('recording defaults are not silently forced on', () {
    final entity = userSettingsModelToUserSettings(
      _model(friendsSocial: _ch(true, true)),
    );

    expect(entity.recordCameraDefault, isFalse);
    expect(entity.recordScreenDefault, isFalse);
  });
}
