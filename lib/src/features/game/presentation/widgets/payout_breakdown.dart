import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The exact maths behind a settled game: both stakes, the pot, the platform
/// rake and what it left the player with.
///
/// The server settles the numbers and sends them on the frame, so this is what
/// actually happened rather than a recomputation. When settlement is switched
/// off (`money.enforce`), the arithmetic still shows — it is the result the game
/// is worth — but the balance line is replaced by a note that nothing moved.
class PayoutBreakdown extends ConsumerWidget {
  const PayoutBreakdown({super.key, required this._gameState});

  final GameState _gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.payout;
    final stake = _gameState.stakeAmount;

    if (stake == null || stake.isZero || _gameState.isSpectator) {
      return const SizedBox.shrink();
    }

    final rakeBps = _gameState.settlementRakeBps;
    final rake =
        _gameState.rakeAmount ?? Money.fromNumWithCurrency(0, stake.currency);

    final pot = stake + stake;
    final winner = _gameState.winnerSide;
    final hasWon = winner != null && winner == _gameState.ownSide;
    final isDrawn = winner == null;
    final opponent =
        (_gameState.ownSide == .white
            ? _gameState.blackPlayerNickname
            : _gameState.whitePlayerNickname) ??
        '';

    final total = isDrawn ? stake : stake - rake;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        // Its own spacing: a casual game renders nothing here, and spacing from
        // the card would leave a gap under the score.
        const SizedBox(height: 18),
        _PayoutRow(label: l10n.yourStake, amount: stake, isFirst: true),
        _PayoutRow(
          label: l10n.opponentStake(opponent: opponent),
          amount: stake,
        ),
        _PayoutRow(label: l10n.pot, amount: pot),
        if (!isDrawn)
          _PayoutRow(
            // The rate comes from the frame, not from the copy: the mockup says
            // 10% and the server charges 5%, and only one of them is settling
            // this game.
            label: rakeBps == null
                ? l10n.rake
                : l10n.rakePercent(percent: formatBasisPoints(rakeBps)),
            amount: rake,
            isNegative: true,
          ),
        _PayoutRow(
          label: isDrawn
              ? l10n.refunded
              : hasWon
              ? l10n.creditedToBalance
              : l10n.paidToOpponent(opponent: opponent),
          amount: total,
          color: isDrawn
              ? Palette.ink
              : hasWon
              ? Palette.green
              : Palette.red,
          isTotal: true,
        ),
        const SizedBox(height: 8),
        _SettlementNote(isSettled: _gameState.isSettled ?? false),
        // A forfeit is the one result that feels arbitrary — say out loud that
        // the rule runs both ways, from whichever side of it the player is on.
        if (_gameState.status == .forfeited) ...[
          const SizedBox(height: 6),
          Text(
            hasWon ? l10n.symmetryWin(opponent: opponent) : l10n.symmetry,
            style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
          ),
        ],
      ],
    );
  }
}

/// Where the player's money stands after the game — the real balance when the
/// ledger moved, an honest disclaimer when it did not.
class _SettlementNote extends ConsumerWidget {
  const _SettlementNote({required this.isSettled});

  final bool isSettled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.payout;

    if (!isSettled) {
      return Text(
        l10n.notSettled,
        style: AppText.caption.copyWith(color: Palette.inkDim),
      );
    }

    final balance = ref.watch(walletBalanceProvider).value;

    if (balance == null) return const SizedBox.shrink();

    return Text(
      l10n.balanceNow(balance: balance.availableUsd.toStringAsFixed(2)),
      style: AppText.captionStrong,
    );
  }
}

class _PayoutRow extends StatelessWidget {
  const _PayoutRow({
    required this.label,
    required this.amount,
    this.color,
    this.isFirst = false,
    this.isNegative = false,
    this.isTotal = false,
  });

  final String label;
  final Money amount;
  final Color? color;
  final bool isFirst;
  final bool isNegative;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: Border(
          top: isFirst
              ? const BorderSide(color: Palette.line)
              : BorderSide.none,
          bottom: isTotal
              ? BorderSide.none
              : const BorderSide(color: Palette.line),
        ),
      ),
      child: Row(
        crossAxisAlignment: .center,
        children: [
          Expanded(
            child: Text(
              label,
              style: isTotal
                  ? AppText.bodyBold
                  : AppText.captionStrong.copyWith(color: Palette.inkDim),
            ),
          ),
          if (isNegative)
            Text('−', style: AppText.captionStrong.copyWith(color: color)),
          CoinAmount(
            amount: formatMoneyNoTrailingZeroes(amount),
            size: isTotal ? 14 : 13,
            color: color,
            style: isTotal ? AppText.bodyBold : AppText.captionStrong,
          ),
        ],
      ),
    );
  }
}
