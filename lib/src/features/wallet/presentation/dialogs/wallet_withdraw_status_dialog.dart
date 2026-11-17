import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_code_refusal.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_navigation.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/withdrawal_status_view.dart';
import 'package:url_launcher/url_launcher.dart';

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
        const SizedBox(height: 16),
        if (isRefused)
          _InfoPanel(
            text: t.withdrawStatus.returned(
              amount: walletAmount(withdrawal.totalChargeUsd),
            ),
          )
        else if (withdrawal.status == .cancelled)
          _InfoPanel(
            text: t.withdrawStatus.cancelledBack(
              amount: walletAmount(withdrawal.totalChargeUsd),
            ),
          )
        else if (withdrawal.isUnderReview)
          _ReviewPanel(withdrawal: withdrawal)
        else if (!withdrawal.isSettled)
          Text(
            t.withdrawStatus.live,
            style: AppText.captionFaint,
            textAlign: .center,
          ),
        const SizedBox(height: 20),
        _Actions(withdrawal: withdrawal),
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
    final view = withdrawalStatusView(context, withdrawal, isHeadline: true);

    return KeyedSubtree(
      key: E2eKeys.withdrawStatusChip,
      child: DepositStatusPill(tone: view.tone, label: view.label),
    );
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

  final queuedNote = switch (withdrawal.queuePosition) {
    final position? when isWaiting =>
      t.queuePosition(n: position) +
          (withdrawal.isCancellable ? t.queueCancel : ''),
    _ => isWaiting ? t.queuedNow : t.queuedDone,
  };

  final totalTime = withdrawal.totalTime;

  return [
    _Step(
      state: isWaiting && !withdrawal.isUnderReview ? .now : .done,
      title: t.queued,
      time: _timeOf(withdrawal.createdAt),
      note: queuedNote,
    ),
    if (withdrawal.isUnderReview)
      _Step(
        state: .hold,
        title: t.reviewStep,
        time: _timeOf(withdrawal.reviewStartedAt),
        note: t.reviewNote,
      ),
    if (withdrawal.heldUntil != null)
      _Step(
        state: .hold,
        title: t.heldStep(
          time: walletDate(withdrawal.heldUntil, withTime: true),
        ),
        note: t.heldNote,
      ),
    if (status == .cancelled)
      _Step(
        state: .refused,
        title: t.cancelledStep,
        time: _timeOf(withdrawal.cancelledAt),
      )
    else if (status == .awaitingKyc)
      _Step(state: .hold, title: t.kycStep, note: t.kycNote)
    else if (isRefused)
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
    else if (status != .unknown) ...[
      _Step(
        state: isBroadcasting
            ? .now
            : isSent
            ? .done
            : .todo,
        title: t.processingStep,
        time: _timeOf(withdrawal.approvedAt),
        note: isBroadcasting ? t.processingNow : t.processingDone,
      ),
      _Step(
        state: isSent ? .done : .todo,
        title: t.sentStep,
        time: _timeOf(withdrawal.submittedAt),
        note: withdrawal.txHash == null ? t.sentPending : null,
        trailing: withdrawal.txHash == null
            ? null
            : _SentTx(txHash: withdrawal.txHash!, explorerTxUrl: explorerTxUrl),
      ),
      _Step(
        state: isSent ? .done : .todo,
        title: t.creditedStep,
        time: _timeOf(withdrawal.completedAt),
        note: isSent
            ? t.creditedNote(
                    amount: walletAmount(withdrawal.netAmount),
                    address: walletShortHash(withdrawal.toAddress),
                  ) +
                  (totalTime == null
                      ? ''
                      : t.totalTime(
                          duration: _durationText(context, totalTime),
                        ))
            : null,
      ),
    ],
  ];
}

String? _timeOf(DateTime? at) =>
    at == null ? null : walletDate(at, withTime: true);

/// A payout time a person can read at a glance: "under a minute", "12 minutes",
/// "1 h 12 m".
String _durationText(BuildContext context, Duration took) {
  final t = context.t.wallet.withdrawStatus;

  final minutes = took.inMinutes;

  if (minutes < 1) return t.durationUnderMinute;

  if (minutes == 1) return t.durationOneMinute;

  if (minutes < 60) return t.durationMinutes(n: minutes);

  return t.durationHours(h: minutes ~/ 60, m: minutes % 60);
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

/// What a refusal or a cancel means for the money: it came back.
class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.redFill12,
        border: Border.all(color: Palette.redBorder),
        borderRadius: AppRadii.brMd,
      ),
      child: Text(
        text,
        style: AppText.caption.copyWith(color: Palette.ink, height: 1.45),
      ),
    );
  }
}

/// Why a request is being looked at, said the same way to everyone: the wire
/// carries no reason and this panel must never hint at one.
class _ReviewPanel extends StatelessWidget {
  const _ReviewPanel({required this.withdrawal});

  final WalletWithdrawal withdrawal;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.withdrawStatus;

    // The reserved figure, as the cancelled and refused panels give it back:
    // with the fee on top it is more than the payout.
    final points = [
      t.reviewReserved(amount: walletAmount(withdrawal.totalChargeUsd)),
      t.reviewEta(hours: withdrawal.reviewEtaHours),
      t.reviewNothing,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.cautionFill12,
        border: Border.all(color: Palette.caution),
        borderRadius: AppRadii.brMd,
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            spacing: 8,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 16,
                color: Palette.caution,
              ),
              Expanded(child: Text(t.reviewTitle, style: AppText.bodyBold)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            t.reviewBody,
            style: AppText.caption.copyWith(
              color: Palette.inkDim,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          ...points.map(
            (point) => Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                crossAxisAlignment: .start,
                spacing: 8,
                children: [
                  const Icon(Icons.check, size: 13, color: Palette.green),
                  Expanded(
                    child: Text(
                      point,
                      style: AppText.caption.copyWith(color: Palette.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The mail a person sends to a human about a withdrawal under review: to
/// support, under the withdrawal's own number.
Uri withdrawalSupportUri(String subject) => Uri(
  scheme: 'mailto',
  path: supportEmail,
  queryParameters: {'subject': subject},
);

/// What can be done from here, by stage. There is always a way to close.
class _Actions extends HookConsumerWidget {
  const _Actions({required this.withdrawal});

  final WalletWithdrawal withdrawal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.withdrawStatus;

    final isCancelling = useState(false);
    final error = useState<String?>(null);

    final status = withdrawal.status;
    final isAwaitingKyc = status == .awaitingKyc;
    final isWaiting = status == .requested || isAwaitingKyc;
    final canCancel = isWaiting && withdrawal.isCancellable;

    final isVerificationOpen =
        isAwaitingKyc &&
        ref.watch(kycStandingProvider).asData?.value.status != .inReview;

    final showsHistory =
        status == .completed ||
        status == .rejected ||
        status == .failed ||
        status == .cancelled;

    Future<void> cancel() async {
      isCancelling.value = true;
      error.value = null;

      try {
        await ref
            .read(walletActionsProvider.notifier)
            .cancelWithdrawal(withdrawal.id);

        // Cancelled on the server, and the list is being read again. The
        // spinner stays until that list says CANCELLED and the button goes
        // with it: offered again in between, a second tap would only be told
        // the withdrawal is already on its way.
        return;
      } on WithdrawalNotCancellableException {
        if (!context.mounted) return;

        error.value = t.cancelTooLate;
        ref.invalidate(walletWithdrawalsProvider);
      } on Object catch (e) {
        if (!context.mounted) return;

        final text = e.toString();

        error.value = t.cancelFailed(
          error: text.length > 120 ? '${text.substring(0, 120)}…' : text,
        );
      }

      if (context.mounted) isCancelling.value = false;
    }

    final buttons = [
      if (isVerificationOpen)
        GoldButton(
          key: E2eKeys.withdrawVerify,
          onPressed: () => const VerificationRoute().go(context),
          expand: true,
          child: Text(t.verify),
        ),
      if (canCancel)
        GhostButton(
          key: E2eKeys.withdrawCancel,
          onPressed: isCancelling.value ? null : cancel,
          expand: true,
          child: isCancelling.value ? const PfSpinner() : Text(t.cancel),
        ),
      if (withdrawal.isUnderReview)
        GhostButton(
          key: E2eKeys.withdrawTalkToHuman,
          onPressed: () => unawaited(
            launchUrl(
              withdrawalSupportUri(t.talkSubject(id: withdrawal.id)),
              mode: .externalApplication,
            ),
          ),
          expand: true,
          child: Text(t.talkToHuman),
        ),
      GhostButton(
        key: E2eKeys.withdrawStatusClose,
        onPressed: () => closeWalletRoute(context),
        expand: true,
        child: Text(t.close),
      ),
      if (showsHistory)
        GoldButton(
          key: E2eKeys.withdrawViewHistory,
          // The history modal takes this one's place over the same page, as
          // the mockup's `location.hash = "history"` does.
          onPressed: () => const WalletHistoryRoute().pushReplacement(context),
          expand: true,
          child: Text(t.history),
        ),
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (error.value != null) ...[
          Text(
            error.value!,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
          const SizedBox(height: 12),
        ],
        if (buttons.length > 2)
          Column(crossAxisAlignment: .stretch, spacing: 10, children: buttons)
        else
          Row(
            spacing: 10,
            children: buttons.map((button) => Expanded(child: button)).toList(),
          ),
        if (canCancel) ...[
          const SizedBox(height: 10),
          Text(t.cancelNote, style: AppText.captionFaint, textAlign: .center),
        ],
      ],
    );
  }
}
