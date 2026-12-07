import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/repositories/user_roles_repository.dart';

class FindAccountsUseCase {
  const FindAccountsUseCase({required this._repository});

  final UserRolesRepository _repository;

  /// Nothing to look for reads as no match, without asking the server —
  /// except the backers filter (EG-877), which lists every backer.
  Future<List<AccountRoles>> call(String nickname, {bool isBacker = false}) {
    final prefix = nickname.trim();

    if (prefix.isEmpty && !isBacker) return Future.value(const []);

    return _repository.find(prefix, isBacker: isBacker);
  }
}

class GrantRoleUseCase {
  const GrantRoleUseCase({required this._repository});

  final UserRolesRepository _repository;

  Future<AccountRoles> call(int userId, AccountRole role) =>
      _repository.grant(userId, role);
}

class RevokeRoleUseCase {
  const RevokeRoleUseCase({required this._repository});

  final UserRolesRepository _repository;

  Future<AccountRoles> call(int userId, AccountRole role) =>
      _repository.revoke(userId, role);
}

class GetRoleChangesUseCase {
  const GetRoleChangesUseCase({required this._repository});

  final UserRolesRepository _repository;

  Future<List<RoleChange>> call({int limit = 50}) =>
      _repository.changes(limit: limit);
}
