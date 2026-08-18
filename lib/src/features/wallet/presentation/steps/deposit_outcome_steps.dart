import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';

/// Less arrived than was promised.
///
/// Deliberately not an error screen: the shortfall is still money, it is
/// already on the balance, and the address keeps accepting the rest.
class DepositUnderpaidStep extends StatelessWidget {
  const DepositUnderpaidStep({
    super.key,
    required this.intent,
    required this.onDone,
  });

  final WalletDepositIntent intent;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.deposit;
    final remaining = intent.expectedAmountUsd - intent.receivedAmountUsd;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        DepositHeading(
          title: t.underpaidTitle,
          subtitle: DepositSubtitle(t.underpaidSubtitle),
        ),
        const SizedBox(height: 18),
        DepositAmountPair(
          leftLabel: t.expectedLabel,
          leftValue: walletAmount(intent.expectedAmountUsd),
          rightLabel: t.receivedLabel,
          rightValue: walletAmount(intent.receivedAmountUsd),
          isRightGood: true,
        ),
        const SizedBox(height: 16),
        DepositCopyField(value: intent.address, copyLabel: t.copy),
        const SizedBox(height: 12),
        Text(
          t.sendRemaining(amount: walletAmount(remaining)),
          style: AppText.caption.copyWith(color: Palette.inkDim),
        ),
        const SizedBox(height: 4),
        Text(
          t.keepAmount(amount: walletAmount(intent.receivedAmountUsd)),
          style: AppText.caption.copyWith(color: Palette.inkFaint),
        ),
        if (intent.unmatchedDeposits.isNotEmpty) ...[
          const SizedBox(height: 14),
          DepositStrayNotice(deposits: intent.unmatchedDeposits),
        ],
        const SizedBox(height: 20),
        GhostButton(expand: true, onPressed: onDone, child: Text(t.done)),
      ],
    );
  }
}

/// The request timed out with nothing on the address.
///
/// The address is permanent — only the request lapsed — so the copy says so
/// plainly rather than warning about sending to a dead address.
class DepositExpiredStep extends StatelessWidget {
  const DepositExpiredStep({
    super.key,
    required this.intent,
    required this.onStartOver,
  });

  final WalletDepositIntent intent;
  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.deposit;

    return _OutcomeShell(
      icon: Icons.schedule_rounded,
      color: Palette.yellow,
      title: t.expiredTitle,
      subtitle: t.expiredSubtitle,
      body: DepositCopyField(value: intent.address, copyLabel: t.copy),
      actionLabel: t.startOver,
      onAction: onStartOver,
    );
  }
}

/// Every transfer against the request failed on-chain.
class DepositRejectedStep extends StatelessWidget {
  const DepositRejectedStep({
    super.key,
    required this.intent,
    required this.onStartOver,
  });

  final WalletDepositIntent intent;
  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.deposit;
    final failed = intent.deposits.where((d) => d.status == .failed);

    return _OutcomeShell(
      icon: Icons.error_outline_rounded,
      color: Palette.red,
      title: t.rejectedTitle,
      subtitle: t.rejectedSubtitle,
      body: failed.isEmpty
          ? null
          : DepositExplorerLink(
              txHash: failed.first.txHash,
              urlTemplate: intent.explorerTxUrl,
            ),
      actionLabel: t.tryAgain,
      onAction: onStartOver,
    );
  }
}

/// The user cancelled, or a newer request took over. Both are dead ends whose
/// only sensible move is to start again.
class DepositClosedStep extends StatelessWidget {
  const DepositClosedStep({
    super.key,
    required this.isSuperseded,
    required this.onStartOver,
  });

  final bool isSuperseded;
  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.deposit;

    return _OutcomeShell(
      icon: Icons.replay_rounded,
      color: Palette.inkDim,
      title: isSuperseded ? t.supersededTitle : t.cancelledTitle,
      actionLabel: t.startOver,
      onAction: onStartOver,
    );
  }
}

class _OutcomeShell extends StatelessWidget {
  const _OutcomeShell({
    required this.icon,
    required this.color,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.subtitle,
    this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Palette.navy3,
            shape: .circle,
            border: Border.all(color: color),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(height: 16),
        DepositHeading(
          title: title,
          subtitle: subtitle == null ? null : DepositSubtitle(subtitle!),
        ),
        if (body != null) ...[const SizedBox(height: 18), body!],
        const SizedBox(height: 20),
        GoldButton(expand: true, onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
