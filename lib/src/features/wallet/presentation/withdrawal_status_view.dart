import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';

/// What a withdrawal's status chip says and how it is coloured.
///
/// The one place the words and tones live: the withdrawal's own screen and the
/// money history both read it, so a request is never called two things.
///
/// With [isHeadline] set the answer is the screen's verdict — "Completed" or
/// "In progress", one line for the whole request. Without it, the history's
/// finer reading: where exactly a request that is still moving stands.
({DepositTone tone, String label}) withdrawalStatusView(
  BuildContext context,
  WalletWithdrawal withdrawal, {
  bool isHeadline = false,
}) {
  final t = context.t.wallet;

  return switch (withdrawal.status) {
    .completed => (
      tone: .good,
      label: isHeadline
          ? t.withdrawalStatus.completed
          : t.withdrawStatus.credited,
    ),
    .rejected => (tone: .bad, label: t.withdrawalStatus.rejected),
    .failed => (tone: .bad, label: t.withdrawalStatus.failed),
    .cancelled => (
      tone: .bad,
      label: isHeadline
          ? t.withdrawStatus.cancelled
          : t.withdrawalStatus.cancelled,
    ),
    .awaitingKyc => (tone: .pending, label: t.withdrawStatus.awaitingKyc),
    .unknown => (tone: .neutral, label: t.withdrawStatus.unknown),
    _ when withdrawal.isUnderReview => (
      tone: .pending,
      label: t.withdrawStatus.underReview,
    ),
    _ when isHeadline => (tone: .pending, label: t.withdrawStatus.inProgress),
    .requested when withdrawal.heldUntil != null => (
      tone: .pending,
      label: t.withdrawStatus.held,
    ),
    .requested => (tone: .pending, label: t.withdrawStatus.queued),
    _ => (tone: .pending, label: t.withdrawStatus.processing),
  };
}
