import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';

/// The admin roles API (`/admin/users/**`, ADMIN only; EG-827). Every
/// refusal throws a `RoleChangeException`.
abstract interface class UserRolesRepository {
  /// Accounts whose nickname starts with [nickname], with their roles.
  Future<List<AccountRoles>> find(String nickname);

  /// Grants [role]; answers the roles the account now holds. Granting a role
  /// already held changes nothing.
  Future<AccountRoles> grant(int userId, AccountRole role);

  /// Revokes [role]; answers the roles the account now holds. Revoking a
  /// role not held changes nothing.
  Future<AccountRoles> revoke(int userId, AccountRole role);

  /// The newest [limit] changes first.
  Future<List<RoleChange>> changes({int limit});
}
