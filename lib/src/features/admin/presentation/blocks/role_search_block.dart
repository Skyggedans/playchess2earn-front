import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/admin/application/user_roles_providers.dart';
import 'package:playchess2earn/src/features/admin/presentation/widgets/account_roles_card.dart';

/// The nickname search and the accounts it found.
class RoleSearchBlock extends HookConsumerWidget {
  const RoleSearchBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.admin.roles;
    final nickname = useTextEditingController();
    final query = useState('');
    final isBacker = useState(false);

    void search() => query.value = nickname.text.trim();

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: TextField(
                key: E2eKeys.adminUsersSearchField,
                controller: nickname,
                textInputAction: .search,
                onSubmitted: (_) => search(),
                decoration: InputDecoration(labelText: t.searchLabel),
              ),
            ),
            GoldButton(
              key: E2eKeys.adminUsersSearch,
              onPressed: search,
              child: Text(t.search),
            ),
          ],
        ),
        // Kickstarter backers (EG-877): every account wearing the badge,
        // narrowed by the nickname above when one is typed.
        Align(
          alignment: .centerLeft,
          child: AppFilterChip(
            key: E2eKeys.adminUsersBackersFilter,
            label: t.backersFilter,
            selected: isBacker.value,
            onTap: () => isBacker.value = !isBacker.value,
          ),
        ),
        if (query.value.isEmpty && !isBacker.value)
          Text(t.searchHint, style: AppText.bodyDim)
        else
          _Results(query: query.value, isBacker: isBacker.value),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this._query, required this._isBacker});

  final String _query;
  final bool _isBacker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.admin.roles;
    final accounts = ref.watch(
      accountSearchProvider(_query, isBacker: _isBacker),
    );

    return switch (accounts) {
      AsyncValue(:final value?) when value.isEmpty => EmptyState.line(
        t.noMatches(query: _query),
      ),
      AsyncValue(:final value?) => Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          for (final account in value)
            AccountRolesCard(
              key: ValueKey('admin-users-card-${account.userId}'),
              account: account,
            ),
        ],
      ),
      AsyncError() => PfError(
        t.loadFailed,
        onRetry: () =>
            ref.invalidate(accountSearchProvider(_query, isBacker: _isBacker)),
      ),
      _ => const Center(child: PfSpinner()),
    };
  }
}
