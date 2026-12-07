import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

/// A bot account carries `BOT` among its roles (EG-882). The live-games topic
/// decodes a whole list of boards at once, so one role the client did not know
/// threw for every board and the home page and Watch showed "couldn't load"
/// while four games were running. A role this build does not know yet must
/// decode too, as unknown, rather than take the list down with it.
void main() {
  test('the realtime user decodes a bot role', () {
    final user = StompUserModel.fromJson(const {
      'id': 9,
      'n': 'bot_rookie',
      'r': ['USER', 'BOT'],
      'bt': true,
    });

    expect(user.roles, [Role.USER, Role.BOT]);
  });

  test('the REST user decodes a bot role', () {
    final user = UserModel.fromJson(const {
      'id': 9,
      'nickname': 'bot_rookie',
      'roles': ['USER', 'BOT'],
      'isBot': true,
    });

    expect(user.roles, [Role.USER, Role.BOT]);
  });

  test('a role this build does not know decodes as unknown', () {
    final realtime = StompUserModel.fromJson(const {
      'id': 9,
      'n': 'someone',
      'r': ['USER', 'SOMETHING_NEW'],
    });

    final rest = UserModel.fromJson(const {
      'id': 9,
      'nickname': 'someone',
      'roles': ['USER', 'SOMETHING_NEW'],
    });

    expect(realtime.roles, [Role.USER, Role.UNKNOWN]);
    expect(rest.roles, [Role.USER, Role.UNKNOWN]);
  });
}
