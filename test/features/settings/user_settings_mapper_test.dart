import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/settings/data/mappers/settings_mapper.dart';
import 'package:playchess2earn/src/features/settings/data/models/user_settings_model.dart';

ChannelPrefsModel _ch(bool push, bool email) =>
    ChannelPrefsModel(push: push, email: email);

UserSettingsModel _model({required ChannelPrefsModel friendsSocial}) =>
    UserSettingsModel(
      premove: true,
      autoQueen: false,
      confirmResign: true,
      moveSounds: true,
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
}
