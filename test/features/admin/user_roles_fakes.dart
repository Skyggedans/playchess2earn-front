import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/role_change_action.dart';
import 'package:playchess2earn/src/features/admin/domain/errors/role_change_exception.dart';
import 'package:playchess2earn/src/features/admin/domain/repositories/user_roles_repository.dart';

AccountRoles magnus({List<AccountRole> roles = const [.user]}) =>
    AccountRoles(userId: 5, nickname: 'Magnus', roles: roles);

RoleChange roleChange({
  int id = 1,
  String? actor = 'root',
  String? target = 'Magnus',
  AccountRole role = .moderator,
  RoleChangeAction action = .grant,
}) => RoleChange(
  id: id,
  actorUserId: 1,
  actorNickname: actor,
  targetUserId: 5,
  targetNickname: target,
  role: role,
  action: action,
  createdAt: DateTime(2026, 11, 24, 12, 30),
);

/// An in-memory roles API: grants and revokes change [accounts] the way the
/// server would, and [refusal] makes every change fail with that reason —
/// persistently, so a retried read never settles into data.
class FakeUserRolesRepository implements UserRolesRepository {
  FakeUserRolesRepository({
    List<AccountRoles> accounts = const [],
    this.history = const [],
    this.refusal,
    this.isHistoryBroken = false,
  }) : accounts = [...accounts];

  final List<AccountRoles> accounts;
  final List<RoleChange> history;
  final RoleChangeRefusal? refusal;
  final bool isHistoryBroken;

  final List<String> searches = [];
  final List<(int, AccountRole)> granted = [];
  final List<(int, AccountRole)> revoked = [];
  int historyReads = 0;

  /// The nicknames wearing a Kickstarter backer badge (EG-877).
  Set<String> backers = const {};

  @override
  Future<List<AccountRoles>> find(
    String nickname, {
    bool isBacker = false,
  }) async {
    searches.add(isBacker ? 'backers:$nickname' : nickname);

    return accounts
        .where(
          (account) =>
              account.nickname.toLowerCase().startsWith(nickname.toLowerCase()),
        )
        .where((account) => !isBacker || backers.contains(account.nickname))
        .toList();
  }

  @override
  Future<AccountRoles> grant(int userId, AccountRole role) async {
    if (refusal case final refusal?) throw RoleChangeException(refusal);

    granted.add((userId, role));

    return _replace(userId, (roles) => {...roles, role}.toList());
  }

  @override
  Future<AccountRoles> revoke(int userId, AccountRole role) async {
    if (refusal case final refusal?) throw RoleChangeException(refusal);

    revoked.add((userId, role));

    return _replace(userId, (roles) => roles.where((r) => r != role).toList());
  }

  @override
  Future<List<RoleChange>> changes({int limit = 50}) async {
    historyReads++;

    if (isHistoryBroken) throw const RoleChangeException(.failed);

    return history;
  }

  AccountRoles _replace(
    int userId,
    List<AccountRole> Function(List<AccountRole>) change,
  ) {
    final index = accounts.indexWhere((account) => account.userId == userId);
    final updated = accounts[index].copyWith(
      roles: change(accounts[index].roles),
    );

    accounts[index] = updated;

    return updated;
  }
}
