import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/role_change_action.dart';

/// The back's `UserRole` words, both ways (EG-827).
AccountRole accountRoleFromWire(String source) => switch (source) {
  'ADMIN' => .admin,
  'MODERATOR' => .moderator,
  'USER' => .user,
  'SERVICE' => .service,
  'ANONYMOUS' => .anonymous,
  _ => .unknown,
};

String accountRoleToWire(AccountRole role) => switch (role) {
  .admin => 'ADMIN',
  .moderator => 'MODERATOR',
  .user => 'USER',
  .service => 'SERVICE',
  .anonymous => 'ANONYMOUS',
  .unknown => throw ArgumentError.value(role, 'role', 'cannot be sent'),
};

/// The roles in the page's order — staff first — and nothing unknown twice.
List<AccountRole> accountRolesFromWire(List<String> source) =>
    source.map(accountRoleFromWire).toSet().toList()
      ..sort((a, b) => a.index.compareTo(b.index));

RoleChangeAction roleChangeActionFromWire(String source) => switch (source) {
  'GRANT' => .grant,
  'REVOKE' => .revoke,
  _ => .unknown,
};

DateTime epochToDateTime(int source) =>
    DateTime.fromMillisecondsSinceEpoch(source);
