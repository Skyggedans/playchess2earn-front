import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/enums/account_lock_kind.dart';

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

  // What the lockout screen branches on (EG-782): history and withdrawal open
  // under a freeze, closed under a ban.
  test('the lock kind decodes, and an unknown or absent one is null', () {
    UserModel withKind(String? kind) => UserModel(
      id: 7,
      email: 'a@example.com',
      nickname: 'winged004',
      lock: AccountLockModel(reason: 'r', lockedAt: 1700000000000, kind: kind),
    );

    expect(
      userModelToUser(withKind('FREEZE')).lock?.kind,
      AccountLockKind.freeze,
    );
    expect(userModelToUser(withKind('BAN')).lock?.kind, AccountLockKind.ban);
    expect(userModelToUser(withKind('MUTE')).lock?.kind, isNull);
    expect(userModelToUser(withKind(null)).lock?.kind, isNull);
  });

  test('the lock kind is read off the wire', () {
    final model = AccountLockModel.fromJson(const {
      'reason': 'r',
      'lockedAt': 1700000000000,
      'kind': 'FREEZE',
    });

    expect(model.kind, 'FREEZE');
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
