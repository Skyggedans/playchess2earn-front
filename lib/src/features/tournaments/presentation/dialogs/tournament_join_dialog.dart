import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// Confirms an entry fee before it is escrowed.
///
/// Only shown when there is money at stake — a free tournament joins on the
/// button, because a confirmation that asks nothing is a click for its own
/// sake. Returns true when the player went through with it.
Future<bool> showTournamentJoinDialog(
  BuildContext context, {
  required Tournament tournament,
}) async {
  if (tournament.prize.entryFee <= 0) return true;

  final confirmed = await showDialog<bool>(
    context: context,
    barrierColor: Palette.overlayScrim,
    builder: (_) => TournamentJoinDialog(tournament: tournament),
  );

  return confirmed ?? false;
}

/// What entering costs, what it buys, and whether the balance covers it.
class TournamentJoinDialog extends ConsumerWidget {
  const TournamentJoinDialog({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.join;
    final fee = _tournament.prize.entryFee;
    final balance = ref.watch(walletBalanceProvider).value;

    // Until the balance is known the button stays live: refusing on a value
    // that has not loaded would block a player who can perfectly well afford it.
    final canAfford = balance == null || balance.availableUsd >= fee;

    return Dialog(
      backgroundColor: Palette.navy1,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Text(t.title, style: AppText.h2),
              const SizedBox(height: 6),
              Text(_tournament.name, style: AppText.bodyDim),
              const SizedBox(height: 20),
              _Row(label: t.entry, amount: fee, isStrong: true),
              const SizedBox(height: 10),
              _Row(label: t.pool, amount: _tournament.prize.pool),
              if (balance != null) ...[
                const SizedBox(height: 10),
                _Row(label: t.balance, amount: balance.availableUsd),
              ],
              const SizedBox(height: 16),
              Text(t.escrowNote, style: AppText.captionFaint),
              const SizedBox(height: 22),
              // Wrap rather than Row: at a narrow width the two labels are
              // longer than the dialog, and a clipped "Top up to join" is the
              // one button the player most needs to be able to read.
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: .end,
                children: [
                  GhostButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Text(t.cancel),
                  ),
                  if (canAfford)
                    GoldButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text('${t.confirm} ${formatMoney(fee)}'),
                    )
                  else
                    GoldButton(
                      onPressed: () async {
                        Navigator.of(context).pop(false);

                        await showWalletDepositDialog(context);
                      },
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(t.topUp),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.amount,
    this.isStrong = false,
  });

  final String label;
  final double amount;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppText.caption),
        const Spacer(),
        CoinAmount(
          amount: formatMoney(amount),
          size: isStrong ? 15 : 13,
          style: isStrong ? AppText.bodyBold : AppText.caption,
        ),
      ],
    );
  }
}
