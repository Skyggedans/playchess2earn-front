import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/role_change_action.dart';

part 'account_roles.freezed.dart';

/// An account and the roles it holds, as the roles page shows it (EG-827).
@Freezed(fromJson: false, toJson: false)
abstract class AccountRoles with _$AccountRoles {
  const factory AccountRoles({
    required int userId,
    required String nickname,
    required List<AccountRole> roles,
  }) = _AccountRoles;
}

/// One row of the role audit trail. A nickname is null only for an account
/// that no longer exists.
@Freezed(fromJson: false, toJson: false)
abstract class RoleChange with _$RoleChange {
  const factory RoleChange({
    required int id,
    required int actorUserId,
    String? actorNickname,
    required int targetUserId,
    String? targetNickname,
    required AccountRole role,
    required RoleChangeAction action,
    required DateTime createdAt,
  }) = _RoleChange;
}
