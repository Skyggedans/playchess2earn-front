import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/conflict.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/fair_play/integration/fair_play_consent_adapter.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// Picks a stake and opens a staked session.
///
/// Only the stakes the server published are offered — the amount is never free
/// text, and the server refuses anything it did not publish anyway.
class PuzzleEntryDialog extends HookConsumerWidget {
  const PuzzleEntryDialog({
    super.key,
    required this._mode,
    this._initialStake,
    this._tableId,
  });

  final PuzzleModeInfo _mode;

  /// The stake to arrive on — the one an open seat was waiting at, so joining
  /// it does not ask the player to find the amount again. Honoured only when
  /// it is one the server published; anything else falls back to the default.
  final double? _initialStake;

  /// The open table the player tapped, if they arrived from a live card.
  ///
  /// Sent only while [_initialStake] is still the selected stake: the table is
  /// open at that one amount, so a player who moves the chip has stopped
  /// asking for it and wants an ordinary seat at the new price.
  final String? _tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.puzzles;
    final copy = _mode.key.copy(context);
    final stakes = _mode.stakes;
    final stake = useState<double>(_openingStake(stakes));

    final isBusy = useState(false);
    final balanceAsync = ref.watch(walletBalanceProvider);

    // Null until the wallet has answered. A balance on its way is not a zero:
    // judged as one, a slow network told a funded player to deposit (EG-767).
    final balance = balanceAsync.value?.availableUsd;
    final isBalanceFailed =
        balance == null && balanceAsync.hasError && !balanceAsync.isLoading;

    final isBalancePending = balance == null && !isBalanceFailed;
    final hasFunds = balance != null && balance >= stake.value;
    final isShort = balance != null && balance < stake.value;

    Future<void> start() async {
      if (isBusy.value || !hasFunds) return;

      isBusy.value = true;

      // Paid modes open only with consent to the fair-play checks (EG-825);
      // the player is asked here rather than refused by the server.
      final isConsented = await ensurePaidPlayConsent(context, ref);

      if (!context.mounted) return;

      if (!isConsented) {
        isBusy.value = false;

        return;
      }

      try {
        final session = await ref
            .read(startPuzzleSessionUseCaseProvider)
            .call(
              mode: _mode.key,
              stake: stake.value,
              tableId: stake.value == _initialStake ? _tableId : null,
            );

        if (context.mounted) {
          // The stake has left the balance, so the pill in the app bar is stale
          // the moment the session opens.
          ref.invalidate(walletBalanceProvider);
          Navigator.of(context).pop();
          PuzzleSessionRoute(session.id).go(context);
        }
      } catch (error) {
        if (context.mounted) {
          isBusy.value = false;

          // A 409 is the table itself, not the request: somebody filled it
          // while the dialog was open. Say so, and re-read the strip so the
          // card the player is looking at goes away.
          final isTableGone = isConflictError(error);

          if (isTableGone) ref.invalidate(puzzleHubProvider);

          // A 403 here is the server's own consent check (EG-825), reached
          // when the pre-check above could not read the record.
          final isConsentMissing =
              error is DioException && error.response?.statusCode == 403;

          final message = isTableGone
              ? t.entry.tableGone
              : (isConsentMissing ? t.entry.consentRequired : t.entry.failed);

          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
        }
      }
    }

    return ShakeableDialog(
      child: Dialog(
        backgroundColor: Palette.navy2,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                // `.em-glyph` / `.em-title` / `.em-blurb` — what this arena is
                // before what it costs.
                Icon(_mode.key.icon, size: 34, color: _mode.key.accent),
                const SizedBox(height: 8),
                Text(copy.name, style: AppText.h2, textAlign: .center),
                const SizedBox(height: 6),
                Text(copy.blurb, style: AppText.bodyDim, textAlign: .center),
                const SizedBox(height: 18),
                Text(
                  t.entry.stakeLabel.toUpperCase(),
                  style: AppText.captionFaint,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in stakes)
                      AppFilterChip(
                        label: puzzleAmount(option),
                        selected: option == stake.value,
                        onTap: () => stake.value = option,
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _SummaryRow(label: t.entry.entry, amount: stake.value),
                _SummaryRow(
                  label: _payoutLabel(context, _mode),
                  amount: _payout(_mode, stake.value),
                  multiplier: _multiplier(context, _mode, stake.value),
                  isAccented: true,
                ),
                if (balance != null)
                  _SummaryRow(label: t.entry.balance, amount: balance),
                const SizedBox(height: 14),
                if (isBalanceFailed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _BalanceFailedLine(
                      onRetry: () => ref.invalidate(walletBalanceProvider),
                    ),
                  ),
                if (isShort)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      t.entry.notEnough,
                      style: AppText.caption.copyWith(color: Palette.red),
                    ),
                  ),
                // Say plainly what happens to the money. This copy is only
                // reachable because the server enabled the mode, which requires
                // enforcement to be on — so the escrow is real.
                Text(
                  '${puzzleAmount(stake.value)} ${t.entry.escrow}',
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
                const SizedBox(height: 4),
                // Said before the stake is committed (EG-824): a paid payout
                // waits for its fair-play review.
                Text(
                  t.entry.reviewNotice,
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
                const SizedBox(height: 16),
                if (!isShort)
                  // Live only on a balance that covers the stake: while it
                  // loads the label waits on a spinner, and on a failed read
                  // the line above offers the retry.
                  GoldButton(
                    expand: true,
                    isBusy: isBalancePending,
                    onPressed: isBusy.value || !hasFunds ? null : start,
                    child: Text(
                      '${_callToAction(context, _mode.key)} · '
                      '${puzzleAmount(stake.value)}',
                    ),
                  )
                else
                  GoldButton(
                    expand: true,
                    onPressed: () {
                      Navigator.of(context).pop();
                      const WalletDepositRoute().push<void>(context);
                    },
                    child: Text(t.entry.addFunds),
                  ),
                const SizedBox(height: 10),
                GhostButton(
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(t.entry.cancel),
                ),
                const SizedBox(height: 12),
                // `.em-fair` — the promise the escrow line above makes good on.
                Row(
                  mainAxisAlignment: .center,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: Palette.inkFaint,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        t.entry.fairPlay,
                        textAlign: .center,
                        style: AppText.caption.copyWith(
                          color: Palette.inkFaint,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The stake the dialog opens on: the seat's own when it is one on offer,
  /// otherwise the second published stake — the first is the teaser.
  double _openingStake(List<double> stakes) {
    final initial = _initialStake;

    if (initial != null && stakes.contains(initial)) return initial;

    return stakes.length > 1 ? stakes[1] : (stakes.firstOrNull ?? 0);
  }

  /// The button says what pressing it does in this arena (`result.jsx:83`).
  String _callToAction(BuildContext context, PuzzleMode mode) {
    final t = context.t.puzzles.entry;

    return switch (mode) {
      .duel => t.findOpponent,
      .race => t.joinRace,
      .tournament => t.enterTournament,
      _ => t.start,
    };
  }

  /// Rush pays a multiple of the stake, and the multiple is the bet — so it
  /// sits beside the payout (`result.jsx:74`). Read off the net payout shown
  /// next to it, so the two figures always agree. Null for every other mode.
  String? _multiplier(BuildContext context, PuzzleModeInfo mode, double stake) {
    if (mode.key != .rush || stake <= 0) return null;

    final value = _payout(mode, stake) / stake;

    return context.t.puzzles.entry.multiplier(value: value.toStringAsFixed(1));
  }

  String _payoutLabel(BuildContext context, PuzzleModeInfo mode) {
    final t = context.t.puzzles.entry;

    return switch (mode.key) {
      .rush => t.targetPayout,
      .duel => t.winnerTakes,
      .tournament => t.prizeFund(count: mode.seats),
      _ => t.prizePot(count: mode.seats),
    };
  }

  /// What the mode pays a winner at this stake, net of rake — the same maths the
  /// server settles by, shown before the player commits.
  double _payout(PuzzleModeInfo mode, double stake) {
    final gross = switch (mode.key) {
      .rush => stake * (mode.multiplierBps ?? 0) / 10000,
      _ => stake * mode.seats,
    };

    return gross * (10000 - mode.rakeBps) / 10000;
  }
}

/// Says the balance could not be read, with the one way forward beside it.
class _BalanceFailedLine extends StatelessWidget {
  const _BalanceFailedLine({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.entry;

    return Row(
      children: [
        Expanded(
          child: Text(
            t.balanceFailed,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ),
        const SizedBox(width: 10),
        GhostButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          onPressed: onRetry,
          child: Text(t.balanceRetry),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.amount,
    this.multiplier,
    this.isAccented = false,
  });

  final String label;
  final double amount;

  /// A trailing `· N×` after the amount, for the one mode that pays a multiple.
  final String? multiplier;

  final bool isAccented;

  @override
  Widget build(BuildContext context) {
    final color = isAccented ? Palette.yellow : null;
    final multiplier = this.multiplier;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.bodyDim)),
          CoinAmount(amount: puzzleAmount(amount), size: 14, color: color),
          if (multiplier != null)
            Text(
              ' · $multiplier',
              style: AppText.bodyBold.copyWith(color: color),
            ),
        ],
      ),
    );
  }
}

/// Opens the entry dialog for [mode], preselecting [initialStake] when it is
/// one of the mode's published stakes, and binding the dialog to [tableId]
/// while that stake is the selected one.
Future<void> showPuzzleEntryDialog(
  BuildContext context,
  PuzzleModeInfo mode, {
  double? initialStake,
  String? tableId,
}) => showDialog<void>(
  context: context,
  builder: (_) => PuzzleEntryDialog(
    mode: mode,
    initialStake: initialStake,
    tableId: tableId,
  ),
);
