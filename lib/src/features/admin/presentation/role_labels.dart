import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/errors/role_change_exception.dart';

/// A role's word on the page.
String roleLabel(BuildContext context, AccountRole role) {
  final t = context.t.admin.roles.role;

  return switch (role) {
    .admin => t.admin,
    .moderator => t.moderator,
    .user => t.user,
    .service => t.service,
    .anonymous => t.anonymous,
    .unknown => t.unknown,
  };
}

/// The sentence for a refusal: the server's code, read as a person would.
String refusalMessage(BuildContext context, Object error) {
  final t = context.t.admin.roles.refusal;
  final refusal = error is RoleChangeException ? error.refusal : null;

  return switch (refusal) {
    .notGrantable => t.notGrantable,
    .selfRevoke => t.selfRevoke,
    .lastAdmin => t.lastAdmin,
    .serviceAccount => t.serviceAccount,
    .notFound => t.notFound,
    .forbidden => t.forbidden,
    .failed || null => t.failed,
  };
}

/// The wire word of a grantable role, for a stable key.
String roleKeyOf(AccountRole role) => role.name.toUpperCase();
