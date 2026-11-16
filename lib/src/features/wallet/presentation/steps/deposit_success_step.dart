import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';

/// Step 4 — the money is on the balance.
///
/// Also serves the overpaid case: sending too much is not punished, so it gets
/// the same green screen with a line explaining the difference.
class DepositSuccessStep extends StatelessWidget {
  const DepositSuccessStep({
    super.key,
    required this.intent,
    required this.onDone,
    required this.onCreateGame,
    this.confirmedIn,
  });

  final WalletDepositIntent intent;

  /// From the transfer's arrival to its credit, when this screen saw the
  /// credit happen. The server keeps no credit time, so a request found
  /// already credited has none, and none is shown.
  final Duration? confirmedIn;
  final VoidCallback onDone;
  final VoidCallback onCreateGame;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.deposit;
    final isOverpaid = intent.state == .overpaid;

    final settled = intent.deposits.where((d) => d.status != .failed);
    final txHash = settled.isEmpty ? null : settled.last.txHash;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        const _SuccessMark(),
        const SizedBox(height: 16),
        DepositHeading(
          title: isOverpaid ? t.overpaidTitle : t.successTitle,
          subtitle: isOverpaid
              ? DepositSubtitle(
                  t.overpaidSubtitle(
                    received: walletAmount(intent.receivedAmountUsd),
                    expected: walletAmount(intent.expectedAmountUsd),
                  ),
                )
              : null,
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Palette.yellowFill12,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.lineStrong),
          ),
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                t.successCredited(
                  amount: walletAmount(intent.receivedAmountUsd),
                ),
                style: AppText.h2.copyWith(color: Palette.green),
              ),
              const SizedBox(height: 2),
              Text(
                t.newBalance(amount: walletAmount(intent.balanceUsd)),
                style: AppText.caption.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
        ),
        if (confirmedIn != null) ...[
          const SizedBox(height: 12),
          Text(
            t.confirmedIn(minutes: max(1, confirmedIn!.inMinutes)),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ],
        if (txHash != null) ...[
          const SizedBox(height: 12),
          Align(
            alignment: .centerLeft,
            child: DepositExplorerLink(
              txHash: txHash,
              urlTemplate: intent.explorerTxUrl,
            ),
          ),
        ],
        if (intent.unmatchedDeposits.isNotEmpty) ...[
          const SizedBox(height: 14),
          DepositStrayNotice(deposits: intent.unmatchedDeposits),
        ],
        const SizedBox(height: 20),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: GhostButton(
                expand: true,
                onPressed: onDone,
                child: Text(t.done),
              ),
            ),
            Expanded(
              child: GoldButton(
                expand: true,
                onPressed: onCreateGame,
                child: Text(t.createGame),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Palette.navy3,
        shape: .circle,
        border: Border.all(color: Palette.green),
      ),
      child: const Icon(Icons.check_rounded, color: Palette.green, size: 26),
    );
  }
}
