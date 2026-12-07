import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';

/// The creator pool on today's data and the payout list (EG-875): each
/// creator's attributed pledges and share, the cents rounding and the
/// threshold leave over, and every payout to mark paid with its method.
class AdminPayoutsTab extends HookConsumerWidget {
  const AdminPayoutsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final pool = ref.watch(adminKickstarterPoolProvider);
    final payouts = ref.watch(adminKickstarterPayoutsProvider);
    final isBusy = useState(false);
    final manage = ref.read(manageKickstarterUseCaseProvider);

    Future<void> generate() async {
      isBusy.value = true;

      try {
        await manage.generatePayouts();
        ref.invalidate(adminKickstarterPayoutsProvider);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    Future<void> download() async {
      try {
        await ref.read(fileSaverProvider)(
          filename: 'kickstarter-payouts.csv',
          text: await manage.payoutsCsv(),
          mimeType: 'text/csv',
        );
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        switch (pool) {
          AsyncData(:final value) => _Pool(pool: value),
          AsyncError() => PfError(
            t.loadError,
            onRetry: () => ref.invalidate(adminKickstarterPoolProvider),
          ),
          _ => const PfSpinner(),
        },
        Wrap(
          spacing: 8,
          children: [
            GoldButton(
              isBusy: isBusy.value,
              onPressed: isBusy.value ? null : generate,
              child: Text(t.generate),
            ),
            GhostButton(onPressed: download, child: Text(t.exportPayouts)),
          ],
        ),
        switch (payouts) {
          AsyncData(:final value) => Column(
            crossAxisAlignment: .stretch,
            spacing: 8,
            children: [for (final payout in value) _PayoutTile(payout: payout)],
          ),
          AsyncError() => PfError(
            t.loadError,
            onRetry: () => ref.invalidate(adminKickstarterPayoutsProvider),
          ),
          _ => const PfSpinner(),
        },
      ],
    );
  }
}

class _Pool extends StatelessWidget {
  const _Pool({required this.pool});

  final CreatorPool pool;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.admin;

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 6,
          children: [
            Text(
              '${t.pool}: ${formatCents(pool.poolCents)}',
              style: AppText.h3,
            ),
            Text(
              '${t.remainder}: ${formatCents(pool.remainderCents)}',
              style: AppText.caption,
            ),
            for (final share in pool.shares)
              Text(
                '${share.nickname ?? '#${share.influencerId}'} · '
                '${t.basis} ${formatCents(share.basisCents)} · '
                '${t.share} ${formatCents(share.shareCents)}'
                '${share.isEligible ? '' : ' · ${t.ineligible}'}'
                '${share.isBelowThreshold ? ' · ${t.belowThreshold}' : ''}',
                style: AppText.body,
              ),
          ],
        ),
      ),
    );
  }
}

class _PayoutTile extends HookConsumerWidget {
  const _PayoutTile({required this.payout});

  final CreatorPayout payout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final method = useTextEditingController(text: payout.method ?? '');
    final comment = useTextEditingController(text: payout.comment ?? '');
    final isPaid = payout.status == .paid;

    Future<void> save(CreatorPayoutStatus status) async {
      try {
        await ref
            .read(manageKickstarterUseCaseProvider)
            .updatePayout(
              payout.id,
              status: status,
              paidOn: status == .paid ? DateTime.now() : null,
              method: method.text,
              comment: comment.text,
            );
        ref.invalidate(adminKickstarterPayoutsProvider);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      }
    }

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Text(
              '${payout.nickname ?? '#${payout.influencerId}'} · '
              '${formatCents(payout.amountCents)} · '
              '${isPaid ? '${t.paid} ${payout.paidOn ?? ''}' : t.toPay}',
              style: AppText.bodyBold.copyWith(
                color: isPaid ? Palette.green : null,
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: method,
                    decoration: InputDecoration(
                      labelText: t.method,
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 320,
                  child: TextField(
                    controller: comment,
                    decoration: InputDecoration(
                      labelText: t.comment,
                      isDense: true,
                    ),
                  ),
                ),
                GhostButton(
                  onPressed: () => save(isPaid ? .toPay : .paid),
                  child: Text(isPaid ? t.toPay : t.markPaid),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
