/// Why the server turned a role change or a read away (EG-827).
enum RoleChangeRefusal {
  /// `ROLE_NOT_GRANTABLE`: only ADMIN and MODERATOR are changed by hand.
  notGrantable,

  /// `ROLE_SELF_REVOKE`: an admin revoking their own ADMIN.
  selfRevoke,

  /// `ROLE_LAST_ADMIN`: the revoke would leave nobody holding ADMIN.
  lastAdmin,

  /// `ROLE_SERVICE_ACCOUNT`: a platform-run account gets no staff role.
  serviceAccount,

  /// 404: the account is gone.
  notFound,

  /// 403: the caller is no longer an admin.
  forbidden,

  /// Anything else — the network, a 500.
  failed,
}

class RoleChangeException implements Exception {
  const RoleChangeException(this.refusal);

  final RoleChangeRefusal refusal;

  @override
  String toString() => 'RoleChangeException($refusal)';
}
