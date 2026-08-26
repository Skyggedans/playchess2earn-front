import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

/// The width the design gives the popover.
const _popoverWidth = 336.0;

/// How wide the popover will actually draw — the design's width, or the screen
/// minus a margin when that is narrower.
///
/// Public because the pill that opens it has to offset the overlay by exactly
/// this: the popover hangs from the pill's right edge, and a guess that missed
/// by a few pixels on a phone would hang it off the side of the screen.
double balancePopoverWidth(BuildContext context) {
  final room = MediaQuery.sizeOf(context).width - 16;

  return room < _popoverWidth ? room : _popoverWidth;
}

/// What the header's balance pill opens: the three buckets the money is in,
/// both actions, and any request already on its way out.
///
/// Everything money-related is two clicks from here — which is the point. The
/// wallet is a layer over whatever the user was doing, so this hands off to the
/// deposit and withdraw modals rather than navigating anywhere.
class BalancePopover extends ConsumerWidget {
  const BalancePopover({super.key, required this.onDismiss});

  /// Closes the popover. Called before every hand-off, so the layer that opens
  /// on top of it does not leave this hanging behind it.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.popover;

    final balanceAsync = ref.watch(walletBalanceProvider);
    final balance = balanceAsync.asData?.value;

    // Only read once the popover is open — the pill itself never needs it.
    final withdrawals = ref.watch(walletWithdrawalsProvider).asData?.value;

    final inFlight = withdrawals
        ?.where((withdrawal) => !withdrawal.isSettled)
        .firstOrNull;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: balancePopoverWidth(context),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.lineStrong),
          boxShadow: surfaceShadow,
        ),
        child: balance == null
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: balanceAsync.hasError
                    ? PfMuted(t.cantLoad)
                    : const Center(child: PfSpinner()),
              )
            : Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  _AvailableHero(amountUsd: balance.availableUsd),
                  const SizedBox(height: 8),
                  _BucketGrid(balance: balance),
                  const SizedBox(height: 10),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: GoldButton(
                          onPressed: () {
                            onDismiss();
                            const WalletDepositRoute().push<void>(context);
                          },
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          expand: true,
                          child: Text(t.addFunds),
                        ),
                      ),
                      Expanded(
                        child: GhostButton(
                          onPressed: () {
                            onDismiss();
                            const WalletWithdrawRoute().push<void>(context);
                          },
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          expand: true,
                          child: Text(t.withdraw),
                        ),
                      ),
                    ],
                  ),
                  if (inFlight != null) ...[
                    const SizedBox(height: 10),
                    _InFlightRow(
                      withdrawal: inFlight,
                      onOpen: () {
                        onDismiss();
                        WalletWithdrawStatusRoute(
                          inFlight.id,
                        ).push<void>(context);
                      },
                    ),
                  ],
                  const SizedBox(height: 4),
                  _HistoryLink(onDismiss: onDismiss),
                ],
              ),
      ),
    );
  }
}

/// The number that answers "can I play right now" — the only one on gold.
class _AvailableHero extends StatelessWidget {
  const _AvailableHero({required this.amountUsd});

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
class _BucketGrid extends StatelessWidget {
  const _BucketGrid({required this.balance});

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
            child: _Bucket(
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
            child: _Bucket(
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

class _Bucket extends StatelessWidget {
  const _Bucket({required this.label, required this.amountUsd, this.note});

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

/// The request already moving, and the way into it. A payout takes minutes, so
/// "where is my money" has to be answerable from the pill.
class _InFlightRow extends StatelessWidget {
  const _InFlightRow({required this.withdrawal, required this.onOpen});

  final WalletWithdrawal withdrawal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    // The same two words the status screen's timeline uses, rather than the
    // wire status: "approved" is a step in our queue, not news to the person
    // waiting for their money.
    final status = withdrawal.status == .requested
        ? t.withdrawStatus.queued
        : t.withdrawStatus.processingStep;

    return Material(
      color: Palette.yellowFill08,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brSm,
        side: const BorderSide(color: Palette.lineStrong),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: AppRadii.brSm,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            spacing: 9,
            children: [
              const PulsingDot(color: Palette.yellow),
              Expanded(
                child: Text(
                  t.popover.inFlight(
                    amount: walletAmount(withdrawal.amount),
                    status: status.toLowerCase(),
                  ),
                  style: AppText.captionStrong,
                ),
              ),
              const Icon(Icons.arrow_forward, size: 14, color: Palette.yellow),
            ],
          ),
        ),
      ),
    );
  }
}

/// Out to the full ledger. The popover is a summary; the profile is the record.
class _HistoryLink extends StatelessWidget {
  const _HistoryLink({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {
        onDismiss();
        const MyProfileTabRoute('balance').go(context);
      },
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 8),
        tapTargetSize: .shrinkWrap,
      ),
      child: Text(
        '${context.t.wallet.popover.fullHistory} ↗',
        style: AppText.caption.copyWith(color: Palette.inkFaint),
      ),
    );
  }
}
