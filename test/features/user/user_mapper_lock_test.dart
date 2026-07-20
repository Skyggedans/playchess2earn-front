import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';

void main() {
  test('the account lock maps across, decoding its timestamps', () {
    const model = UserModel(
      id: 7,
      email: 'a@example.com',
      nickname: 'winged004',
      lock: AccountLockModel(
        reason: 'Engine assistance confirmed by Tribunal',
        lockedAt: 1700000000000,
        lockedUntil: 1702592000000,
        caseId: 1531,
      ),
    );

    final entity = userModelToUser(model);

    expect(entity.lock?.reason, 'Engine assistance confirmed by Tribunal');
    expect(entity.lock?.caseId, 1531);
    expect(
      entity.lock?.lockedAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    expect(
      entity.lock?.lockedUntil,
      DateTime.fromMillisecondsSinceEpoch(1702592000000),
    );
  });

  // Null means permanent — the one semantic that must not be lost in mapping.
  test('a permanent lock keeps its null term', () {
    const model = UserModel(
      id: 7,
      email: 'a@example.com',
      nickname: 'winged004',
      lock: AccountLockModel(
        reason: 'Engine assistance confirmed by Tribunal',
        lockedAt: 1700000000000,
      ),
    );

    final entity = userModelToUser(model);

    expect(entity.lock, isNotNull);
    expect(entity.lock?.lockedUntil, isNull);
  });

  test('an unlocked user maps to a null lock', () {
    const model = UserModel(id: 7, email: 'a@example.com', nickname: 'alex');

    expect(userModelToUser(model).lock, isNull);
  });

  // The lock only ever arrives on /user/@me; the STOMP payload has no such
  // field, so a user learned over the socket is never treated as locked.
  test('a stomp user maps to a null lock', () {
    const model = StompUserModel(
      id: 7,
      email: 'a@example.com',
      nickname: 'alex',
    );

    expect(stompUserModelToUser(model).lock, isNull);
  });
}
