import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/admin/application/user_roles_providers.dart';
import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/presentation/dialogs/role_change_dialog.dart';
import 'package:playchess2earn/src/features/admin/presentation/role_labels.dart';
import 'package:playchess2earn/src/features/admin/presentation/widgets/role_chip.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// One account found by the search: its roles, and a grant or revoke button
/// for each of the two staff roles. Every change is confirmed first; a
/// refusal is said in words under the buttons.
class AccountRolesCard extends HookConsumerWidget {
  const AccountRolesCard({super.key, required this._account});

  final AccountRoles _account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.admin.roles;
    final busyRole = useState<AccountRole?>(null);
    final failure = useState<String?>(null);
    final isSelf = ref.watch(currentUserProvider).value?.id == _account.userId;

    Future<void> change(AccountRole role) async {
      final isGrant = !_account.roles.contains(role);
      final isConfirmed = await confirmRoleChange(
        context,
        nickname: _account.nickname,
        role: role,
        isGrant: isGrant,
      );

      if (!isConfirmed || !context.mounted) return;

      busyRole.value = role;
      failure.value = null;

      try {
        if (isGrant) {
          await ref.read(grantRoleUseCaseProvider).call(_account.userId, role);
        } else {
          await ref.read(revokeRoleUseCaseProvider).call(_account.userId, role);
        }

        ref
          ..invalidate(accountSearchProvider)
          ..invalidate(roleChangesProvider);
      } on Object catch (error) {
        if (!context.mounted) return;

        failure.value = refusalMessage(context, error);
      } finally {
        if (context.mounted) busyRole.value = null;
      }
    }

    return PfCard(
      key: E2eKeys.adminUsersAccount(_account.userId),
      titleWidget: Row(
        spacing: 10,
        children: [
          Flexible(
            child: Text(
              _account.nickname,
              style: AppText.h3.copyWith(fontSize: 17),
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          if (isSelf)
            Text(
              t.you,
              style: AppText.captionStrong.copyWith(color: Palette.inkDim),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final role in _account.roles) RoleChip(role: role)],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final role in AccountRole.grantable)
                _RoleToggle(
                  key: E2eKeys.adminUsersRoleToggle(
                    _account.userId,
                    roleKeyOf(role),
                  ),
                  role: role,
                  isHeld: _account.roles.contains(role),
                  isBusy: busyRole.value == role,
                  isEnabled: busyRole.value == null,
                  onPressed: () => change(role),
                ),
            ],
          ),
          if (failure.value case final message?)
            Text(
              message,
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
        ],
      ),
    );
  }
}

/// Grant when the role is not held, revoke when it is.
class _RoleToggle extends StatelessWidget {
  const _RoleToggle({
    super.key,
    required this._role,
    required this._isHeld,
    required this._isBusy,
    required this._isEnabled,
    required this._onPressed,
  });

  final AccountRole _role;
  final bool _isHeld;
  final bool _isBusy;
  final bool _isEnabled;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t.admin.roles;
    final role = roleLabel(context, _role);
    final onPressed = _isEnabled ? _onPressed : null;

    if (_isHeld) {
      return GhostButton(
        onPressed: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(t.revoke(role: role)),
      );
    }

    return GoldButton(
      onPressed: onPressed,
      isBusy: _isBusy,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(t.grant(role: role)),
    );
  }
}
