import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/admin/data/mappers/user_roles_enum_converters.dart';
import 'package:playchess2earn/src/features/admin/data/mappers/user_roles_mapper.dart';
import 'package:playchess2earn/src/features/admin/data/models/user_roles_models.dart';
import 'package:playchess2earn/src/features/admin/data/repositories/user_roles_repository_impl.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/role_change_action.dart';
import 'package:playchess2earn/src/features/admin/domain/errors/role_change_exception.dart';
import 'package:playchess2earn/src/features/admin/domain/usecases/user_roles_use_cases.dart';

import 'user_roles_fakes.dart';

DioException _refused(int status, [String? code]) {
  final options = RequestOptions(path: '/admin/users/5/roles/ADMIN');

  return DioException(
    requestOptions: options,
    response: Response<Map<String, dynamic>>(
      requestOptions: options,
      statusCode: status,
      data: {'code': status, 'message': 'refused', 'error': ?code},
    ),
  );
}

void main() {
  group('the wire', () {
    test(
      'an account reads with its roles, staff first, unknown words kept',
      () {
        final account = accountRolesToEntity(
          AccountRolesModel.fromJson({
            'userId': 5,
            'nickname': 'Magnus',
            'roles': ['USER', 'MODERATOR', 'ADMIN', 'SUPERHERO'],
          }),
        );

        expect(account.userId, 5);
        expect(account.nickname, 'Magnus');
        expect(account.roles, [
          AccountRole.admin,
          AccountRole.moderator,
          AccountRole.user,
          AccountRole.unknown,
        ]);
      },
    );

    test('an account with no roles field reads as holding none', () {
      final account = accountRolesToEntity(
        AccountRolesModel.fromJson({'userId': 5, 'nickname': 'Magnus'}),
      );

      expect(account.roles, isEmpty);
    });

    test(
      'an audit row reads with both nicknames, its role, action and time',
      () {
        final change = roleChangeToEntity(
          RoleChangeModel.fromJson({
            'id': 9,
            'actorUserId': 1,
            'actorNickname': 'root',
            'targetUserId': 5,
            'targetNickname': null,
            'role': 'MODERATOR',
            'action': 'REVOKE',
            'createdAt': 1764000000000,
          }),
        );

        expect(change.id, 9);
        expect(change.actorNickname, 'root');
        expect(change.targetNickname, isNull);
        expect(change.role, AccountRole.moderator);
        expect(change.action, RoleChangeAction.revoke);
        expect(
          change.createdAt,
          DateTime.fromMillisecondsSinceEpoch(1764000000000),
        );
      },
    );

    test('a grantable role goes out as the server spells it', () {
      expect(accountRoleToWire(.admin), 'ADMIN');
      expect(accountRoleToWire(.moderator), 'MODERATOR');
      expect(() => accountRoleToWire(.unknown), throwsArgumentError);
    });

    test('only admin and moderator are grantable', () {
      expect(AccountRole.grantable, [AccountRole.admin, AccountRole.moderator]);
      expect(AccountRole.service.isGrantable, isFalse);
      expect(AccountRole.user.isGrantable, isFalse);
    });
  });

  group('a refusal', () {
    for (final (status, code, refusal) in [
      (400, 'ROLE_NOT_GRANTABLE', RoleChangeRefusal.notGrantable),
      (409, 'ROLE_SELF_REVOKE', RoleChangeRefusal.selfRevoke),
      (409, 'ROLE_LAST_ADMIN', RoleChangeRefusal.lastAdmin),
      (409, 'ROLE_SERVICE_ACCOUNT', RoleChangeRefusal.serviceAccount),
      (404, null, RoleChangeRefusal.notFound),
      (403, null, RoleChangeRefusal.forbidden),
      (401, null, RoleChangeRefusal.forbidden),
      (500, null, RoleChangeRefusal.failed),
    ]) {
      test('$status ${code ?? 'with no code'} reads as $refusal', () {
        expect(refusalOf(_refused(status, code)), refusal);
      });
    }
  });

  group('the use cases', () {
    test('an empty search asks the server nothing', () async {
      final repo = FakeUserRolesRepository();

      expect(await FindAccountsUseCase(repository: repo).call('   '), isEmpty);
      expect(repo.searches, isEmpty);
    });

    test('a search is trimmed before it is sent', () async {
      final repo = FakeUserRolesRepository(accounts: [magnus()]);

      final found = await FindAccountsUseCase(repository: repo).call(' mag ');

      expect(repo.searches, ['mag']);
      expect(found.single.nickname, 'Magnus');
    });
  });
}
