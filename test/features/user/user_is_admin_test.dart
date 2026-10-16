import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';

/// The client acts on one role only: ADMIN decides whether the sponsor review
/// page and its menu entry are drawn. The server still refuses every admin
/// call from anyone else, so a wrong "yes" here costs a 403 and a wrong "no"
/// hides the page from the person who needs it.
void main() {
  test('an account holding ADMIN is an administrator', () {
    const model = UserModel(id: 1, nickname: 'root', roles: [.USER, .ADMIN]);

    expect(userModelToUser(model).isAdmin, isTrue);
  });

  test('an ordinary account is not', () {
    const model = UserModel(id: 2, nickname: 'zoe', roles: [.USER]);

    expect(userModelToUser(model).isAdmin, isFalse);
  });

  test('a moderator is not an administrator', () {
    const model = UserModel(id: 3, nickname: 'mod', roles: [.USER, .MODERATOR]);

    expect(userModelToUser(model).isAdmin, isFalse);
  });

  test('a profile that carries no roles is not an administrator', () {
    const model = UserModel(id: 4, nickname: 'ghost');

    expect(userModelToUser(model).isAdmin, isFalse);
  });

  test('the realtime shape reads the role the same way', () {
    const admin = StompUserModel(id: 1, nickname: 'root', roles: [.ADMIN]);
    const player = StompUserModel(id: 2, nickname: 'zoe');

    expect(stompUserModelToUser(admin).isAdmin, isTrue);
    expect(stompUserModelToUser(player).isAdmin, isFalse);
  });
}
