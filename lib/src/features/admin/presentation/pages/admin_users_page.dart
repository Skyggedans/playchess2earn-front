import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/admin/presentation/blocks/role_changes_block.dart';
import 'package:playchess2earn/src/features/admin/presentation/blocks/role_search_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

/// `/admin/users` (EG-827): find an account by nickname, grant or revoke
/// ADMIN and MODERATOR, and read who changed what.
///
/// For administrators only, and it says so by not existing for anyone else.
/// The server refuses every other caller regardless.
class AdminUsersPage extends ConsumerWidget {
  const AdminUsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.value?.isAdmin != true) return const NotFoundPage();

    return const _RolesPage();
  }
}

class _RolesPage extends StatelessWidget {
  const _RolesPage();

  @override
  Widget build(BuildContext context) {
    final t = context.t.admin.roles;

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 28,
          maxWidth: 760,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Text(t.title, style: AppText.h2),
              Text(t.subtitle, style: AppText.bodyDim),
              const RoleSearchBlock(),
              const SizedBox(height: 8),
              const RoleChangesBlock(),
            ],
          ),
        ),
      ),
    );
  }
}
