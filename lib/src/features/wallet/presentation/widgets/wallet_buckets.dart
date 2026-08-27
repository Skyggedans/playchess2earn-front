import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

/// The balance triptych — available on gold, then the two halves of held money.
///
/// Shared rather than private to the popover: the withdrawal form asks the same
/// question the popover does ("how much of this is actually mine to send"), and
/// two drawings of one balance are two chances to disagree about it.

/// The number that answers "can I play right now" — the only one on gold.
class WalletAvailableHero extends StatelessWidget {
  const WalletAvailableHero({required this.amountUsd, super.key});

  final double amountUsd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        gradient: primaryGradient,
        borderRadius: AppRadii.brMd,
      ),
      child: Row(
        crossAxisAlignment: .baseline,
        textBaseline: .alphabetic,
        children: [
          Expanded(
            child: Text(
              context.t.wallet.popover.available.toUpperCase(),
              style: AppText.caption.copyWith(
                color: Palette.onPrimary,
                fontWeight: .w800,
                letterSpacing: 1,
              ),
            ),
          ),
          Text(
            walletAmount(amountUsd),
            style: AppText.display.copyWith(
              color: Palette.onPrimary,
              fontSize: 26,
            ),
          ),
        ],
      ),
    );
  }
}

/// The two halves of held money, named. "Pending" on its own says the money is
/// gone without saying where.
class WalletBucketGrid extends StatelessWidget {
  const WalletBucketGrid({required this.balance, super.key});

  final WalletBalance balance;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.popover;

    final stakes = balance.escrowStakeCount;
    final requests = balance.pendingWithdrawalCount;

    // IntrinsicHeight so the two cells match even when only one carries a
    // note — a grid with one short tile reads as a rendering slip.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          Expanded(
            child: WalletBucket(
              label: t.inEscrow,
              amountUsd: balance.escrowUsd,
              note: switch (stakes) {
                0 => null,
                1 => t.stakedInOne,
                _ => t.stakedIn(count: stakes),
              },
            ),
          ),
          Expanded(
            child: WalletBucket(
              label: t.pendingWithdrawal,
              amountUsd: balance.pendingWithdrawalUsd,
              note: switch (requests) {
                0 => null,
                1 => t.oneProcessing,
                _ => t.processing(count: requests),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class WalletBucket extends StatelessWidget {
  const WalletBucket({
    required this.label,
    required this.amountUsd,
    this.note,
    super.key,
  });

  final String label;
  final double amountUsd;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          // Two lines' worth of room whether the label needs them or not:
          // "PENDING WITHDRAWAL" wraps and "IN ESCROW" does not, and amounts
          // sitting at different heights read as a broken grid.
          SizedBox(
            height: 26,
            child: Text(
              label.toUpperCase(),
              maxLines: 2,
              style: AppText.captionFaint.copyWith(
                fontSize: 10,
                height: 1.25,
                fontWeight: .w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            walletAmount(amountUsd),
            style: AppText.display.copyWith(fontSize: 17),
          ),
          if (note != null) ...[
            const SizedBox(height: 2),
            Text(note!, style: AppText.captionFaint.copyWith(fontSize: 10.5)),
          ],
        ],
      ),
    );
  }
}
