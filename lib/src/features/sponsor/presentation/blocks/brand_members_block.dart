import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/application/brand_team_controller.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/member_add_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// The brand's team.
///
/// The member holding the budget is marked, because that is the one whose own
/// balance a contribution comes out of — a fact worth being visible to the rest
/// of the team rather than buried in the money card.
///
/// An Owner also manages it: adding a member, changing a role, handing over the
/// budget, removing. Every other role keeps the read-only list; the server
/// refuses the rest, and a menu that only ever fails is worse than none.
class BrandMembersBlock extends StatelessWidget {
  const BrandMembersBlock({
    super.key,
    required this.brand,
    this.isHighlighted = false,
  });

  final Brand brand;

  /// Drawn with a gold edge while the page has just brought the viewer here.
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.members;
    final isEditable = brand.myRole.canManageMembers;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        borderRadius: AppRadii.brXl,
        border: Border.all(
          color: isHighlighted ? Palette.yellow : Colors.transparent,
          width: 2,
        ),
      ),
      child: SurfaceCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Row(
              children: [
                Expanded(child: Text(t.title, style: AppText.h2)),
                if (isEditable)
                  GhostButton(
                    key: E2eKeys.brandTeamAdd,
                    onPressed: () =>
                        showMemberAddDialog(context, slug: brand.slug),
                    child: Text(t.add),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (final member in brand.members)
              _MemberRow(brand: brand, member: member, isEditable: isEditable),
          ],
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.brand,
    required this.member,
    required this.isEditable,
  });

  final Brand brand;
  final BrandMember member;
  final bool isEditable;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.members;

    return Padding(
      key: E2eKeys.brandMemberRow(member.nickname),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          UserAvatar(
            avatarUrl: member.avatarUrl,
            nickname: member.nickname,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text('@${member.nickname}', style: AppText.bodyBold)),
          if (member.isBilling) ...[
            Pill(child: Text(t.billing)),
            const SizedBox(width: 8),
          ],
          Text(roleLabel(context, member.role), style: AppText.caption),
          if (isEditable) _MemberMenu(brand: brand, member: member),
        ],
      ),
    );
  }
}

/// What an Owner can do to one member.
class _MemberMenu extends ConsumerWidget {
  const _MemberMenu({required this.brand, required this.member});

  final Brand brand;
  final BrandMember member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.members;
    // Watched so the controller outlives the awaits below; its state is void.
    ref.watch(brandTeamControllerProvider(brand.slug));

    final team = ref.read(brandTeamControllerProvider(brand.slug).notifier);

    /// A refusal is the server's own sentence, so the owner is told what is
    /// wrong rather than that something was.
    Future<void> run(Future<void> Function() change) async {
      try {
        await change();
      } catch (error) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(apiErrorMessageOf(error) ?? t.actionFailed)),
        );
      }
    }

    Future<void> confirmRemove() async {
      final isConfirmed = await showDialog<bool>(
        context: context,
        builder: (_) => _RemoveDialog(brand: brand, member: member),
      );

      if (isConfirmed ?? false) await run(() => team.remove(member.userId));
    }

    final isBillable = member.role.canSpend;

    final makeBilling = MenuItemButton(
      key: E2eKeys.brandMemberMakeBilling,
      onPressed: isBillable
          ? () => run(() => team.makeBilling(member.userId))
          : null,
      child: Text(t.makeBilling),
    );

    return MenuAnchor(
      menuChildren: [
        SubmenuButton(
          menuChildren: [
            for (final role in SponsorRole.values.where(
              (role) => role != .unknown,
            ))
              MenuItemButton(
                key: E2eKeys.brandMemberRole(role.name),
                onPressed: role == member.role
                    ? null
                    : () => run(() => team.changeRole(member.userId, role)),
                child: Text(roleLabel(context, role)),
              ),
          ],
          child: Text(t.changeRole),
        ),
        if (!member.isBilling)
          isBillable
              ? makeBilling
              : Tooltip(message: t.billingDisabled, child: makeBilling),
        MenuItemButton(
          key: E2eKeys.brandMemberRemove,
          onPressed: confirmRemove,
          child: Text(t.remove),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        key: E2eKeys.brandMemberMenu(member.nickname),
        tooltip: t.menu,
        icon: const Icon(Icons.more_vert),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

class _RemoveDialog extends StatelessWidget {
  const _RemoveDialog({required this.brand, required this.member});

  final Brand brand;
  final BrandMember member;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.members;

    return AlertDialog(
      title: Text(t.removeTitle(nickname: member.nickname)),
      content: Text(t.removeBody(brand: brand.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t.dialog.cancel),
        ),
        GoldButton(
          key: E2eKeys.brandMemberRemoveConfirm,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(t.remove),
        ),
      ],
    );
  }
}
