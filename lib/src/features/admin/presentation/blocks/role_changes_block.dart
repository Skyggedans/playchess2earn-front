import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/admin/application/user_roles_providers.dart';
import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/presentation/role_labels.dart';

/// The audit trail: who granted or revoked which role, newest first.
class RoleChangesBlock extends ConsumerWidget {
  const RoleChangesBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.admin.roles.history;
    final changes = ref.watch(roleChangesProvider);

    return PfCard(
      key: E2eKeys.adminUsersHistory,
      title: t.title,
      child: switch (changes) {
        AsyncValue(:final value?) when value.isEmpty => EmptyState.line(
          t.empty,
        ),
        AsyncValue(:final value?) => Column(
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [for (final change in value) _ChangeRow(change: change)],
        ),
        AsyncError() => PfError(
          context.t.admin.roles.loadFailed,
          onRetry: () => ref.invalidate(roleChangesProvider),
        ),
        _ => const Center(child: PfSpinner()),
      },
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this._change});

  final RoleChange _change;

  @override
  Widget build(BuildContext context) {
    final t = context.t.admin.roles.history;
    final localizations = MaterialLocalizations.of(context);
    final at = _change.createdAt.toLocal();
    final actor = _change.actorNickname ?? t.unknownAccount;
    final target = _change.targetNickname ?? t.unknownAccount;
    final role = roleLabel(context, _change.role);

    final sentence = switch (_change.action) {
      .revoke => t.revoked(actor: actor, role: role, target: target),
      _ => t.granted(actor: actor, role: role, target: target),
    };

    final when =
        '${localizations.formatShortDate(at)} '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(at))}';

    return Column(
      key: ValueKey('admin-role-change-${_change.id}'),
      crossAxisAlignment: .start,
      spacing: 2,
      children: [
        Text(sentence, style: AppText.body),
        Text(when, style: AppText.caption.copyWith(color: Palette.inkDim)),
      ],
    );
  }
}
