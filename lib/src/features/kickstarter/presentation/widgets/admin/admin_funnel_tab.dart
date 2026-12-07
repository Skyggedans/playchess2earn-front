import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';

/// Clicks → launch sign-ups → pledges → amount per creator, their tags
/// beneath, and the flags worth a second look before paying (EG-874, EG-875).
class AdminFunnelTab extends ConsumerWidget {
  const AdminFunnelTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final funnel = ref.watch(adminKickstarterFunnelProvider);

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 10,
      children: [
        Text(t.funnelHeader, style: AppText.caption),
        switch (funnel) {
          AsyncData(:final value) when value.isEmpty => EmptyState.line(
            t.empty,
          ),
          AsyncData(:final value) => Column(
            crossAxisAlignment: .stretch,
            spacing: 10,
            children: [for (final row in value) _FunnelRow(row: row)],
          ),
          AsyncError() => PfError(
            t.loadError,
            onRetry: () => ref.invalidate(adminKickstarterFunnelProvider),
          ),
          _ => const PfSpinner(),
        },
      ],
    );
  }
}

class _FunnelRow extends StatelessWidget {
  const _FunnelRow({required this.row});

  final CreatorFunnelRow row;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.admin;
    final percent = row.clickToPledgePercent;

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 6,
          children: [
            Text(row.nickname ?? t.siteRow, style: AppText.bodyBold),
            Text(
              '${row.clicks} → ${row.subscriptions} → ${row.pledges} → '
              '${formatCents(row.pledgedCents)}',
              style: AppText.body,
            ),
            if (percent != null)
              Text(
                t.conversion(percent: percent.toStringAsFixed(1)),
                style: AppText.caption,
              ),
            if (row.flags.isNotEmpty)
              Wrap(
                spacing: 6,
                children: [
                  for (final flag in row.flags)
                    Text(switch (flag) {
                      .highDroppedShare => t.flags.highDroppedShare,
                      .mostlyMinimumPledges => t.flags.mostlyMinimumPledges,
                      .clicksWithoutConversion =>
                        t.flags.clicksWithoutConversion,
                      .unknown => t.flags.unknown,
                    }, style: AppText.caption.copyWith(color: Palette.yellow)),
                ],
              ),
            for (final tag in row.tags)
              Text(
                '${tag.tag}: ${tag.clicks} → ${tag.subscriptions}',
                style: AppText.caption,
              ),
          ],
        ),
      ),
    );
  }
}
