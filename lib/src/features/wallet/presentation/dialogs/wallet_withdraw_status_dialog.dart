import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_navigation.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';

/// How often an unsettled request is re-read. A payout runs on a queue and a
/// chain, both of which move in minutes, so asking faster only adds load.
const _pollInterval = Duration(seconds: 5);

/// Where one withdrawal stands, drawn by `/wallet/withdraw/:id`.
///
/// Read from the withdrawals list rather than an endpoint of its own: the list
/// is already this user's and already short, and one source means the history
/// table and this screen can never disagree about a status.
class WalletWithdrawStatusDialog extends HookConsumerWidget {
  const WalletWithdrawStatusDialog({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    final withdrawalsAsync = ref.watch(walletWithdrawalsProvider);
    final networks = ref.watch(walletNetworksProvider).asData?.value;

    final withdrawal = withdrawalsAsync.asData?.value
        .where((w) => w.id == id)
        .firstOrNull;

    final isSettled = withdrawal?.isSettled ?? false;

    useInterval(() {
      if (isSettled) return;

      ref.invalidate(walletWithdrawalsProvider);
    }, _pollInterval);

    // The moment it settles the hold has either left the balance or come back
    // to it, so the header's buckets are stale.
    useEffect(() {
      if (!isSettled) return null;

      ref.read(walletActionsProvider.notifier).withdrawalSettled();

      return null;
    }, [isSettled]);

    if (withdrawal == null) {
      return withdrawalsAsync.isLoading
          ? const Center(child: PfSpinner())
          : DepositCard(child: PfMuted(t.withdrawStatus.notFound));
    }

    final explorer = networks
        ?.where((info) => info.network == withdrawal.network)
        .firstOrNull
        ?.explorerTxUrl;

    return DepositCard(
      child: _StatusBody(withdrawal: withdrawal, explorerTxUrl: explorer ?? ''),
    );
  }
}

class _StatusBody extends StatelessWidget {
  const _StatusBody({required this.withdrawal, required this.explorerTxUrl});

  final WalletWithdrawal withdrawal;
  final String explorerTxUrl;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    final networkLabel = switch (withdrawal.network) {
      .eth => t.network.eth,
      .trx => t.network.trx,
    };

    final tokenLabel = switch (withdrawal.token) {
      .usdt => t.token.usdt,
      .usdc => t.token.usdc,
    };

    final isRefused =
        withdrawal.status == .rejected || withdrawal.status == .failed;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: DepositHeading(
                title: t.withdrawStatus.title(
                  amount: walletAmount(withdrawal.amount),
                ),
                subtitle: DepositSubtitle(
                  t.withdrawStatus.destination(
                    token: tokenLabel,
                    network: networkLabel,
                    address: walletShortHash(withdrawal.toAddress),
                  ),
                ),
              ),
            ),
            _StatusChip(withdrawal: withdrawal),
          ],
        ),
        const SizedBox(height: 20),
        _Timeline(steps: _stepsOf(context, withdrawal, explorerTxUrl)),
        if (isRefused) ...[
          const SizedBox(height: 16),
          _RefusalPanel(withdrawal: withdrawal),
        ] else ...[
          const SizedBox(height: 16),
          Text(
            t.withdrawStatus.live,
            style: AppText.captionFaint,
            textAlign: .center,
          ),
        ],
        const SizedBox(height: 20),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: GhostButton(
                onPressed: () => closeWalletRoute(context),
                expand: true,
                child: Text(t.withdrawStatus.close),
              ),
            ),
            Expanded(
              child: GoldButton(
                onPressed: () => const MyProfileTabRoute('wallet').go(context),
                expand: true,
                child: Text(t.withdrawStatus.history),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The headline verdict: in progress, waiting on a person, done, or refused.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.withdrawal});

  final WalletWithdrawal withdrawal;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    final (tone, label) = switch (withdrawal.status) {
      .completed => (DepositTone.good, t.withdrawalStatus.completed),
      .rejected => (DepositTone.bad, t.withdrawalStatus.rejected),
      .failed => (DepositTone.bad, t.withdrawalStatus.failed),
      .cancelled => (DepositTone.bad, t.withdrawStatus.cancelled),
      .awaitingKyc => (DepositTone.pending, t.withdrawStatus.awaitingKyc),
      _ when withdrawal.isUnderReview => (
        DepositTone.pending,
        t.withdrawStatus.underReview,
      ),
      _ => (DepositTone.pending, t.withdrawStatus.inProgress),
    };

    return DepositStatusPill(tone: tone, label: label);
  }
}

/// One row of the timeline: where it stands, what it is called, when it
/// happened and what it means.
class _Step {
  const _Step({
    required this.state,
    required this.title,
    this.time,
    this.note,
    this.trailing,
  });

  final _StepState state;
  final String title;
  final String? time;
  final String? note;
  final Widget? trailing;
}

enum _StepState { done, now, hold, todo, refused }

/// The steps a request has been through, is on, and has yet to reach.
///
/// Built from the status alone — there is no client-side step counter, so a
/// reload, a second tab and an email link all draw the same picture.
List<_Step> _stepsOf(
  BuildContext context,
  WalletWithdrawal withdrawal,
  String explorerTxUrl,
) {
  final t = context.t.wallet.withdrawStatus;

  final status = withdrawal.status;
  final isRefused = status == .rejected || status == .failed;
  final isWaiting = status == .requested;
  final isSent = status == .completed;
  final isBroadcasting = status == .processing || status == .approved;

  final filedAt = walletDate(withdrawal.createdAt, withTime: true);

  return [
    _Step(
      state: isWaiting && !withdrawal.isUnderReview ? .now : .done,
      title: t.queued,
      time: filedAt,
      note: isWaiting ? t.queuedNow : t.queuedDone,
    ),
    if (withdrawal.isUnderReview)
      _Step(state: .hold, title: t.reviewStep, note: t.reviewNote),
    if (withdrawal.heldUntil != null)
      _Step(
        state: .hold,
        title: t.heldStep(
          time: walletDate(withdrawal.heldUntil, withTime: true),
        ),
        note: t.heldNote,
      ),
    if (isRefused)
      _Step(
        state: .refused,
        title: status == .rejected ? t.rejectedStep : t.failedStep,
        // A refusal by a person and a refusal by the chain are recorded in
        // different fields; the reader only cares that they are told which
        // happened and why.
        note:
            withdrawal.rejectionReason ??
            withdrawal.failureReason ??
            t.noReason,
      )
    else ...[
      _Step(
        state: isBroadcasting
            ? .now
            : isSent
            ? .done
            : .todo,
        title: t.processingStep,
        time: withdrawal.submittedAt == null
            ? null
            : walletDate(withdrawal.submittedAt, withTime: true),
        note: isBroadcasting ? t.processingNow : t.processingDone,
      ),
      _Step(
        state: isSent ? .done : .todo,
        title: t.sentStep,
        note: withdrawal.txHash == null ? t.sentPending : null,
        trailing: withdrawal.txHash == null
            ? null
            : _SentTx(txHash: withdrawal.txHash!, explorerTxUrl: explorerTxUrl),
      ),
      _Step(
        state: isSent ? .done : .todo,
        title: t.creditedStep,
        note: isSent
            ? t.creditedNote(
                amount: walletAmount(withdrawal.netAmount),
                address: walletShortHash(withdrawal.toAddress),
              )
            : null,
      ),
    ],
  ];
}

/// The hash and its explorer link, once there is one to show.
class _SentTx extends StatelessWidget {
  const _SentTx({required this.txHash, required this.explorerTxUrl});

  final String txHash;
  final String explorerTxUrl;

  @override
  Widget build(BuildContext context) {
    // Wrap rather than Row: the hash and the link together are wider than a
    // phone-width card, and a tx hash that is clipped is a tx hash you cannot
    // check.
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: .center,
      children: [
        Text(walletShortHash(txHash), style: AppText.captionMedium),
        DepositExplorerLink(txHash: txHash, urlTemplate: explorerTxUrl),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.steps});

  final List<_Step> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: steps.indexed
          .map(
            (entry) => _TimelineRow(
              step: entry.$2,
              isLast: entry.$1 == steps.length - 1,
            ),
          )
          .toList(),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step, required this.isLast});

  final _Step step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = switch (step.state) {
      .done => Palette.green,
      .now => Palette.yellow,
      .hold => Palette.caution,
      .refused => Palette.red,
      .todo => Palette.inkFaint,
    };

    final isReached = step.state != .todo;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: .stretch,
        children: [
          _Rail(color: color, state: step.state, isLast: isLast),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          style: AppText.bodyBold.copyWith(
                            color: isReached ? Palette.ink : Palette.inkFaint,
                          ),
                        ),
                      ),
                      if (step.time != null)
                        Text(step.time!, style: AppText.captionFaint),
                    ],
                  ),
                  if (step.note != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      step.note!,
                      style: AppText.caption.copyWith(
                        color: Palette.inkDim,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (step.trailing != null) ...[
                    const SizedBox(height: 5),
                    step.trailing!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dot and the line under it. The line is what makes a list of statuses
/// read as one journey rather than four separate facts.
class _Rail extends StatelessWidget {
  const _Rail({required this.color, required this.state, required this.isLast});

  final Color color;
  final _StepState state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final icon = switch (state) {
      .done => Icons.check,
      .hold => Icons.schedule,
      .refused => Icons.close,
      _ => null,
    };

    return Column(
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: .circle,
            color: state == .todo
                ? Colors.transparent
                : color.withValues(alpha: .18),
            border: Border.all(color: color, width: state == .now ? 2 : 1),
          ),
          child: icon == null ? null : Icon(icon, size: 12, color: color),
        ),
        if (!isLast) Expanded(child: Container(width: 2, color: Palette.line)),
      ],
    );
  }
}

/// What a refusal means for the money: it came back.
class _RefusalPanel extends StatelessWidget {
  const _RefusalPanel({required this.withdrawal});

  final WalletWithdrawal withdrawal;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.withdrawStatus;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.redFill12,
        border: Border.all(color: Palette.redBorder),
        borderRadius: AppRadii.brMd,
      ),
      child: Text(
        t.returned(amount: walletAmount(withdrawal.totalChargeUsd)),
        style: AppText.caption.copyWith(color: Palette.ink, height: 1.45),
      ),
    );
  }
}
