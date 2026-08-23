import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';

/// The wire no longer carries anyone's address but your own.
///
/// The backend fills `email` in on the `/user/@me` paths and leaves it out
/// everywhere else — a public profile, and both players nested on a lobby row.
/// A model that still demanded it would throw on every lobby load.
void main() {
  Map<String, dynamic> userJson({String? email}) => {
    'id': 7,
    if (email != null) 'email': email,
    'nickname': 'kingslayer_x',
    'rating': 1577,
    'reputation': 84,
  };

  test('a public profile decodes without one', () {
    final model = UserModel.fromJson(userJson());

    expect(model.nickname, 'kingslayer_x');
    expect(model.email, isNull);
    expect(userModelToUser(model).email, isNull);
  });

  test('your own record still carries yours', () {
    final model = UserModel.fromJson(userJson(email: 'me@example.com'));

    expect(userModelToUser(model).email, 'me@example.com');
  });

  test('a lobby row decodes with both players addressless', () {
    final game = GameModel.fromJson({
      'id': 'board1',
      'bet': 10,
      'commission': 0,
      'creatorNickname': 'kingslayer_x',
      'time': 180000,
      'timeIncrement': 0,
      'timeLimit': 'LIMITED',
      'type': 'PUBLIC',
      'variant': 'CLASSIC',
      'side': 'RANDOM',
      'status': 'ACCEPTED',
      'recordable': false,
      'createdAt': '2026-08-23T12:00:00.000Z',
      'creator': userJson(),
      'whitePlayer': userJson(),
      'blackPlayer': userJson(),
    });

    expect(game.whitePlayer?.nickname, 'kingslayer_x');
    expect(game.whitePlayer?.email, isNull);
    expect(game.blackPlayer?.email, isNull);
    expect(game.creator?.email, isNull);
  });
}
