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

/// `GET /settings` as the server answers once the two record-by-default fields
/// have left its schema.
Map<String, dynamic> _answer() => {
  'premove': true,
  'autoQueen': false,
  'confirmResign': true,
  'moveSounds': true,
  'pieceSet': 'cburnett',
  'boardTheme': 'brown',
  'challengePolicy': 'EVERYONE',
  'messagePolicy': 'FRIENDS',
  'onlineVisibility': 'FRIENDS',
  'showRatings': true,
  'notifications': {
    for (final category in [
      'yourMove',
      'friendChallenges',
      'friendsSocial',
      'tournamentStarting',
      'pairings',
      'stakeSettled',
      'depositsWithdrawals',
      'tribunal',
    ])
      category: {'push': true, 'email': false},
  },
  'weeklyDigest': false,
};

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

  test(
    'a settings answer without the record-by-default fields still reads',
    () {
      final entity = userSettingsModelToUserSettings(
        UserSettingsModel.fromJson(_answer()),
      );

      expect(entity.premove, isTrue);

      // The server still sends both until its own schema drops them; they are
      // ignored, not a reason to fail the whole settings page.
      final fromToday = UserSettingsModel.fromJson({
        ..._answer(),
        'recordCameraDefault': true,
        'recordScreenDefault': true,
      });

      expect(fromToday.premove, isTrue);
    },
  );

  test('a settings save sends neither record-by-default field', () {
    final entity = userSettingsModelToUserSettings(
      _model(friendsSocial: _ch(true, true)),
    );

    final body = userSettingsToUserSettingsModel(entity).toJson();

    expect(body, isNot(contains('recordCameraDefault')));
    expect(body, isNot(contains('recordScreenDefault')));
    expect(body['premove'], isTrue);
  });

  test('Spectators can see me travels both ways and is off when absent', () {
    final entity = userSettingsModelToUserSettings(
      UserSettingsModel.fromJson({..._answer(), 'showToSpectators': true}),
    );

    expect(entity.isShownToSpectators, isTrue);

    final body = userSettingsToUserSettingsModel(entity).toJson();

    expect(body['showToSpectators'], isTrue);

    // An answer from before the field existed hides the player, never shows.
    final absent = userSettingsModelToUserSettings(
      UserSettingsModel.fromJson(_answer()),
    );

    expect(absent.isShownToSpectators, isFalse);
  });

  // EG-815: the back defaults the field on the way in, so a client that drops
  // it resets the player's choice to off on every autosave.
  test('Show my name in promotion winners travels both ways and is off when '
      'absent', () {
    final entity = userSettingsModelToUserSettings(
      UserSettingsModel.fromJson({..._answer(), 'showInPromoWinners': true}),
    );

    expect(entity.isShownInPromoWinners, isTrue);

    final body = userSettingsToUserSettingsModel(entity).toJson();

    expect(body['showInPromoWinners'], isTrue);

    final absent = userSettingsModelToUserSettings(
      UserSettingsModel.fromJson(_answer()),
    );

    expect(absent.isShownInPromoWinners, isFalse);
    expect(
      userSettingsToUserSettingsModel(absent).toJson()['showInPromoWinners'],
      isFalse,
    );
  });
}
