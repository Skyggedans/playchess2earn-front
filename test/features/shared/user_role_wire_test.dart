import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

/// The backend marks the accounts it runs for itself — the deploy canary's
/// two players — with a SERVICE role next to USER. Their roles ride on the
/// same DTOs as everyone's; a client that did not know the value would fail
/// to decode a profile, a lobby row or a frame with one of them on it.
void main() {
  test('a service account decodes on the REST profile', () {
    final model = UserModel.fromJson({
      'id': 9,
      'nickname': 'canary-white',
      'roles': ['USER', 'SERVICE'],
      'rating': 1500,
      'reputation': 80,
    });

    expect(model.roles, [Role.USER, Role.SERVICE]);
  });

  test('a service account decodes on a STOMP frame', () {
    final model = StompUserModel.fromJson({
      'id': 9,
      'n': 'canary-white',
      'r': ['USER', 'SERVICE'],
    });

    expect(model.roles, contains(Role.SERVICE));
  });
}
