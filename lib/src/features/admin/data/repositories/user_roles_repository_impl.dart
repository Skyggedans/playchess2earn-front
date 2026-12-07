import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/features/admin/data/api/user_roles_api.dart';
import 'package:playchess2earn/src/features/admin/data/mappers/user_roles_enum_converters.dart';
import 'package:playchess2earn/src/features/admin/data/mappers/user_roles_mapper.dart';
import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/errors/role_change_exception.dart';
import 'package:playchess2earn/src/features/admin/domain/repositories/user_roles_repository.dart';

class UserRolesRepositoryImpl implements UserRolesRepository {
  UserRolesRepositoryImpl({required this._api});

  final UserRolesApi _api;

  @override
  Future<List<AccountRoles>> find(String nickname, {bool isBacker = false}) =>
      _guard(() async {
        final models = await _api.find(
          nickname,
          backer: isBacker ? true : null,
        );

        return models.map(accountRolesToEntity).toList();
      });

  @override
  Future<AccountRoles> grant(int userId, AccountRole role) => _guard(
    () async =>
        accountRolesToEntity(await _api.grant(userId, accountRoleToWire(role))),
  );

  @override
  Future<AccountRoles> revoke(int userId, AccountRole role) => _guard(
    () async => accountRolesToEntity(
      await _api.revoke(userId, accountRoleToWire(role)),
    ),
  );

  @override
  Future<List<RoleChange>> changes({int limit = 50}) => _guard(() async {
    final models = await _api.changes(limit);

    return models.map(roleChangeToEntity).toList();
  });

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw RoleChangeException(refusalOf(error));
    }
  }
}

/// The server's code first; the status only where it sent none.
RoleChangeRefusal refusalOf(DioException error) =>
    switch (apiErrorCodeOf(error)) {
      'ROLE_NOT_GRANTABLE' => .notGrantable,
      'ROLE_SELF_REVOKE' => .selfRevoke,
      'ROLE_LAST_ADMIN' => .lastAdmin,
      'ROLE_SERVICE_ACCOUNT' => .serviceAccount,
      _ => switch (error.response?.statusCode) {
        404 => .notFound,
        401 || 403 => .forbidden,
        _ => .failed,
      },
    };
