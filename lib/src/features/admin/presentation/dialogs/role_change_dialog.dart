import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/presentation/role_labels.dart';

/// Asks before a role is granted or revoked, naming the account and the
/// role. Answers true to go ahead.
Future<bool> confirmRoleChange(
  BuildContext context, {
  required String nickname,
  required AccountRole role,
  required bool isGrant,
}) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) =>
        RoleChangeDialog(nickname: nickname, role: role, isGrant: isGrant),
  );

  return isConfirmed ?? false;
}

class RoleChangeDialog extends StatelessWidget {
  const RoleChangeDialog({
    super.key,
    required this._nickname,
    required this._role,
    required this._isGrant,
  });

  final String _nickname;
  final AccountRole _role;
  final bool _isGrant;

  @override
  Widget build(BuildContext context) {
    final t = context.t.admin.roles;
    final role = roleLabel(context, _role);
    final action = _isGrant ? t.grant(role: role) : t.revoke(role: role);

    return AlertDialog(
      title: Text(
        _isGrant
            ? t.confirmGrantTitle(role: role)
            : t.confirmRevokeTitle(role: role),
      ),
      content: Text(
        _isGrant
            ? t.confirmGrantBody(nickname: _nickname, role: role)
            : t.confirmRevokeBody(nickname: _nickname, role: role),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t.cancel),
        ),
        GoldButton(
          key: E2eKeys.adminUsersConfirm,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    );
  }
}
