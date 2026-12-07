import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';

/// Kickstarter backers in the admin (EG-877): import the backer report, the
/// badge each reward tier earns, and the list with each backer's status.
class AdminBackersTab extends HookConsumerWidget {
  const AdminBackersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final csv = useTextEditingController();
    final isBusy = useState(false);
    final backers = ref.watch(adminKickstarterBackersProvider);
    final tiers = ref.watch(adminKickstarterBadgeTiersProvider);
    final manage = ref.read(manageKickstarterUseCaseProvider);

    Future<void> import() async {
      isBusy.value = true;

      try {
        final result = await manage.importBackers(csv.text);

        ref.invalidate(adminKickstarterBackersProvider);

        if (context.mounted) {
          AppSnack.of(context).confirm(
            t.importedBackers(
              rows: result.rows,
              created: result.created,
              updated: result.updated,
            ),
          );
        }
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        SurfaceCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 10,
              children: [
                Text(t.importBackersTitle, style: AppText.h3),
                Text(t.importBackersHint, style: AppText.caption),
                TextField(controller: csv, minLines: 4, maxLines: 12),
                Align(
                  alignment: .centerLeft,
                  child: GoldButton(
                    isBusy: isBusy.value,
                    onPressed: isBusy.value ? null : import,
                    child: Text(t.import),
                  ),
                ),
              ],
            ),
          ),
        ),
        switch (tiers) {
          AsyncData(:final value) => _BadgeTiers(tiers: value),
          AsyncError() => PfError(
            t.loadError,
            onRetry: () => ref.invalidate(adminKickstarterBadgeTiersProvider),
          ),
          _ => const PfSpinner(),
        },
        Text(t.backersList, style: AppText.h3),
        switch (backers) {
          AsyncData(:final value) => Column(
            crossAxisAlignment: .stretch,
            spacing: 4,
            children: [
              for (final backer in value)
                Text(
                  [
                    backer.name,
                    backer.email,
                    backer.tier,
                    formatCents(backer.amountCents),
                    backer.pledgeStatus,
                    if (!backer.isActive) t.inactive,
                    if (backer.linkedUserId != null) t.linked,
                  ].join(' · '),
                  style: AppText.body.copyWith(
                    color: backer.isActive ? null : Palette.inkDim,
                  ),
                ),
            ],
          ),
          AsyncError() => PfError(
            t.loadError,
            onRetry: () => ref.invalidate(adminKickstarterBackersProvider),
          ),
          _ => const PfSpinner(),
        },
      ],
    );
  }
}

/// The tier → badge table as plain lines: `tier | label | icon | rank`.
class _BadgeTiers extends HookConsumerWidget {
  const _BadgeTiers({required this.tiers});

  final List<BackerBadgeTierEntry> tiers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final text = useTextEditingController(
      text: tiers
          .map(
            (tier) =>
                '${tier.tier} | ${tier.label} | ${tier.icon} | ${tier.rank}',
          )
          .join('\n'),
    );

    Future<void> save() async {
      final parsed = text.text
          .split('\n')
          .map((line) => line.split('|').map((cell) => cell.trim()).toList())
          .where((cells) => cells.length >= 2 && cells.first.isNotEmpty)
          .indexed
          .map(
            (row) => BackerBadgeTierEntry(
              tier: row.$2[0],
              label: row.$2[1],
              icon: row.$2.length > 2 && row.$2[2].isNotEmpty
                  ? row.$2[2]
                  : 'rocket',
              rank: row.$2.length > 3
                  ? int.tryParse(row.$2[3]) ?? row.$1 + 1
                  : row.$1 + 1,
            ),
          )
          .toList();

      try {
        await ref.read(manageKickstarterUseCaseProvider).saveBadgeTiers(parsed);
        ref.invalidate(adminKickstarterBadgeTiersProvider);

        if (context.mounted) AppSnack.of(context).confirm(t.saved);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      }
    }

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [
            Text(t.badgeTiersTitle, style: AppText.h3),
            Text(t.badgeTiersHint, style: AppText.caption),
            TextField(controller: text, minLines: 3, maxLines: 10),
            Align(
              alignment: .centerLeft,
              child: GhostButton(onPressed: save, child: Text(t.save)),
            ),
          ],
        ),
      ),
    );
  }
}
