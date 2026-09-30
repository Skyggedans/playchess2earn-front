import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// What stands between this player and a staked rematch.
///
/// A staked rematch escrows both stakes again (GR-SCORE-08), and the server
/// refuses one a player cannot cover. The card and the info bar ask first, so
/// the common case is a button that says what is missing rather than a refusal
/// after the tap.
sealed class RematchStakeBlock {
  const RematchStakeBlock();
}

/// The balance is short of the stake by [shortfall].
final class RematchShortOfStake extends RematchStakeBlock {
  const RematchShortOfStake(this.shortfall);

  final Money shortfall;
}

/// Money play is on a pause — the reality check's breather, which exists only
/// on this client and which nothing else would enforce right after a loss.
final class RematchMoneyPaused extends RematchStakeBlock {
  const RematchMoneyPaused();
}

/// The block for [gameState]'s rematch, or null when nothing stands in the way:
/// a free board, a balance that covers the stake, or a balance not known yet.
///
/// Unknown includes refreshing: right after a round settles the value in hand
/// is the balance from before it, and a winner would be told they are short of
/// money they have just won. The server decides then. The providers are read
/// only on a staked board, so a free one never asks the wallet.
RematchStakeBlock? watchRematchStakeBlock(WidgetRef ref, GameState gameState) {
  final stake = gameState.lobbyGame?.bet;

  if (stake == null || stake.isZero || gameState.isSpectator) return null;

  if (ref.watch(isMoneyPlayBlockedProvider)) return const RematchMoneyPaused();

  final balance = ref.watch(walletBalanceProvider);

  if (!balance.hasValue || balance.isLoading) return null;

  final available = Money.fromNumWithCurrency(
    balance.requireValue.availableUsd,
    stake.currency,
  );

  if (available >= stake) return null;

  return RematchShortOfStake(stake - available);
}

/// The line under the result card's actions that says why the rematch button
/// is not there.
class RematchStakeNotice extends StatelessWidget {
  const RematchStakeNotice({super.key, required this._block});

  final RematchStakeBlock _block;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.rematchStake;

    final text = switch (_block) {
      RematchShortOfStake(:final shortfall) => l10n.needMore(
        amount: formatMoneyNoTrailingZeroes(shortfall),
      ),
      RematchMoneyPaused() => l10n.paused,
    };

    return Text(
      text,
      textAlign: .center,
      style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.45),
    );
  }
}
