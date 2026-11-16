import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';

/// Step 3 — the transfer is on-chain and the confirmations are climbing.
class DepositConfirmingStep extends StatelessWidget {
  const DepositConfirmingStep({
    super.key,
    required this.intent,
    this.etaMinutes = 0,
  });

  final WalletDepositIntent intent;

  /// The minutes the chain takes to settle a transfer, as the server states it
  /// for the network. 0 means unknown, and no estimate is drawn.
  final int etaMinutes;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    final done = intent.confirmations.clamp(0, intent.confirmationsRequired);
    final progress = intent.confirmationsRequired == 0
        ? 1.0
        : done / intent.confirmationsRequired;

    // The chain's time spread evenly over the confirmations still to come,
    // rounded up so the estimate never promises sooner than it can deliver.
    final left = intent.confirmationsRequired - done;
    final minutesLeft = etaMinutes <= 0 || left <= 0
        ? null
        : (etaMinutes * left / intent.confirmationsRequired).ceil();

    final pending = intent.deposits.where((d) => d.status == .detected);
    final txHash = pending.isEmpty ? null : pending.first.txHash;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        DepositHeading(
          title: t.deposit.confirmingTitle,
          subtitle: DepositSubtitle(
            t.deposit.confirmingSubtitle(
              amount: walletAmount(intent.receivedAmountUsd),
              count: intent.confirmationsRequired,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          t.deposit.confirmationsOf(
            done: done,
            total: intent.confirmationsRequired,
          ),
          style: AppText.h2.copyWith(color: Palette.yellow),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: AppRadii.brMd,
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Palette.navy3,
            valueColor: const AlwaysStoppedAnimation(Palette.yellow),
          ),
        ),
        if (minutesLeft != null) ...[
          const SizedBox(height: 8),
          Text(
            t.deposit.minutesLeft(minutes: minutesLeft),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ],
        if (txHash != null) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: .spaceBetween,
            spacing: 12,
            children: [
              Flexible(
                child: Text(
                  walletShortHash(txHash),
                  style: AppText.caption.copyWith(
                    color: Palette.inkFaint,
                    fontFamily: 'monospace',
                  ),
                  overflow: .ellipsis,
                ),
              ),
              DepositExplorerLink(
                txHash: txHash,
                urlTemplate: intent.explorerTxUrl,
              ),
            ],
          ),
        ],
        if (intent.unmatchedDeposits.isNotEmpty) ...[
          const SizedBox(height: 14),
          DepositStrayNotice(deposits: intent.unmatchedDeposits),
        ],
      ],
    );
  }
}
