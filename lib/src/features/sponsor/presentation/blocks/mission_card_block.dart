import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/mission_row.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// What this player can earn from a sponsor, here.
///
/// Renders **only what the viewer can actually earn**. A player who does not
/// clear a mission's floor sees no row for it at all, not a greyed-out one —
/// that is the anti-farm rule from the design, and a card that listed what a
/// fresh multi-account was missing would defeat it.
///
/// The escrow meter is on the card for the same reason it is in the design: the
/// money is real and finite, and a player deciding whether to chase a mission
/// deserves to know how much of it is left.
class MissionCardBlock extends HookConsumerWidget {
  const MissionCardBlock({super.key, this.tournamentId});

  /// Shows only this event's missions when given; everything otherwise.
  final String? tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions;
    final loaded = ref.watch(myMissionClaimsProvider);
    final claims = loaded.value ?? const [];
    final isBusy = useState(false);
    final error = useState<String?>(null);

    final shown = tournamentId == null
        ? claims
        : claims
              .where(
                (claim) =>
                    claim.tournamentId == null ||
                    claim.tournamentId == tournamentId,
              )
              .toList();

    // A failed read says so. Signed out is not a failure: it loads as empty.
    if (loaded.hasError && !loaded.hasValue) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SurfaceCard(
          child: PfError(
            t.loadFailed,
            retryLabel: t.retry,
            onRetry: () => ref.invalidate(myMissionClaimsProvider),
          ),
        ),
      );
    }

    if (shown.isEmpty) return const SizedBox.shrink();

    Future<void> claim(MissionClaim row) async {
      if (isBusy.value) return;

      final snack = AppSnack.of(context);

      // Everything the answer touches is taken before the await: the player may
      // leave the page while the claim is in flight, and a widget ref is dead
      // by then. The claim itself still lands in the list and the balance.
      final claims = ref.read(myMissionClaimsProvider.notifier);
      final container = ProviderScope.containerOf(context);

      isBusy.value = true;
      error.value = null;

      try {
        final paid = await ref.read(claimMissionUseCaseProvider)(row.claimId);

        claims.collected(paid);

        switch (paid.rewardType) {
          case .cash:
            // Only money that moved is announced: with brand money off the
            // claim is paid on the card and the balance has not changed.
            if (paid.credited) {
              container.invalidate(walletBalanceProvider);
              snack.confirm(
                t.toastCash(amount: formatSponsorMoney(paid.rewardAmount)),
              );
            }
          case .promoCode:
            final code = paid.rewardCode ?? row.rewardCode;

            if (code != null) snack.confirm(t.toastCode(code: code));
          // A reward kind this build predates: collected, but not described.
          case .unknown:
            break;
        }
      } catch (_) {
        if (context.mounted) error.value = t.claimFailed;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final message = error.value;

    // The gap belongs to the card, not to the rail: an empty card renders
    // nothing at all, and a rail that kept the gap would leave a hole.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SurfaceCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Text(t.title, style: AppText.h3),
            const SizedBox(height: 12),
            _FundMeter(claims: shown),
            const SizedBox(height: 8),
            for (final row in shown)
              MissionRow(
                claim: row,
                isBusy: isBusy.value,
                onClaim: () => claim(row),
              ),
            if (message != null) ...[
              const SizedBox(height: 10),
              Text(
                message,
                style: AppText.caption.copyWith(color: Palette.red),
              ),
            ],
            const SizedBox(height: 12),
            Text(t.footer, style: AppText.captionFaint),
          ],
        ),
      ),
    );
  }
}

/// How much of the sponsor's money is still on the table.
///
/// One meter over every mission on the card rather than one per row: a player
/// wants to know whether it is worth chasing anything here at all.
class _FundMeter extends StatelessWidget {
  const _FundMeter({required this.claims});

  final List<MissionClaim> claims;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.missions;

    // Summed over distinct missions: two claims on one mission describe one
    // fund, and counting it twice would tell the player there is more.
    final funds = <int, MissionClaim>{
      for (final claim in claims) claim.missionId: claim,
    };

    final left = funds.values.fold<double>(0, (sum, row) => sum + row.fundLeft);
    final total = funds.values.fold<double>(
      0,
      (sum, row) => sum + row.fundTotal,
    );
    final share = total <= 0 ? 0.0 : (left / total).clamp(0.0, 1.0);

    return Column(
      key: E2eKeys.missionFundMeter,
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(t.fund.toUpperCase(), style: AppText.label),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: AppRadii.brSm,
          child: SizedBox(
            height: 8,
            // Stretched: a childless `ColoredBox` under a Row's loose
            // constraints collapses to zero height.
            child: Row(
              crossAxisAlignment: .stretch,
              children: [
                Expanded(
                  flex: (share * 100).round().clamp(0, 100),
                  child: const ColoredBox(color: Palette.yellow),
                ),
                Expanded(
                  flex: 100 - (share * 100).round().clamp(0, 100),
                  child: const ColoredBox(color: Palette.navy3),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          t.fundLeft(
            left: formatSponsorMoney(left),
            total: formatSponsorMoney(total),
          ),
          style: AppText.captionFaint,
        ),
      ],
    );
  }
}
