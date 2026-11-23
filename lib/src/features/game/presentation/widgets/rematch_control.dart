import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/rematch_stake_gate.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Whether the board can be played again: an aborted board is not replayed,
/// and neither is an arena one — the arena pairs both players again
/// (GR-ROUND-09).
bool isRematchable(GameState gameState) =>
    gameState.status != .aborted && gameState.lobbyGame?.type != .tournament;

/// The finished board's one control, and what it does depends on whether an
/// offer is standing: this player's own can be withdrawn, the opponent's can be
/// taken up. It used to send OFFER regardless, which the server refuses while
/// an offer stands — so after closing the result card a player had a button
/// that did nothing. An aborted board has none: the abort already refunded the
/// stakes and took its commission, and the server refuses a rematch there.
///
/// Drawn by the wide bar beside the plates, and under the result in the
/// post-game card on every tier (EG-799) — the compact bar's own full-width
/// row of it is gone.
class RematchControl extends ConsumerWidget {
  const RematchControl({
    super.key,
    required this._gameId,
    required this._gameState,
    this._buttonKey,
  });

  final String _gameId;
  final GameState _gameState;

  /// The key for whichever button this draws, for the end-to-end tests.
  final Key? _buttonKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isRematchable(_gameState)) return const SizedBox.shrink();

    final l10n = context.t.game;
    final controller = ref.watch(gameControllerProvider(_gameId).notifier);
    final nickname = ref.watch(currentUserProvider).value?.nickname;
    final isMyOffer = nickname != null && _gameState.offerNickname == nickname;

    // Offering or accepting a staked rematch puts the stake up again; say what
    // is missing instead of offering a button the server would refuse.
    // Withdrawing an offer of one's own costs nothing.
    final block = isMyOffer && _gameState.rematchOffered
        ? null
        : watchRematchStakeBlock(ref, _gameState);

    if (block != null) {
      return switch (block) {
        RematchShortOfStake(:final shortfall) => _AmberButton(
          key: _buttonKey,
          icon: Icons.add,
          label: context.t.game.rematchStake.needMoreShort(
            amount: formatMoneyNoTrailingZeroes(shortfall),
          ),
          onPressed: () => WalletDepositRoute(
            amount: shortfall.amount.toDecimal().toDouble(),
          ).push<void>(context),
        ),
        RematchMoneyPaused() => _AmberButton(
          key: _buttonKey,
          icon: Icons.pause,
          label: context.t.game.rematchStake.pausedShort,
          onPressed: null,
        ),
      };
    }

    if (!_gameState.rematchOffered) {
      return _AmberButton(
        key: _buttonKey,
        icon: Icons.refresh,
        label: l10n.rematch,
        onPressed: controller.offerRematch,
      );
    }

    if (isMyOffer) {
      return _AmberButton(
        key: _buttonKey,
        icon: Icons.undo,
        label: l10n.rematchWithdraw,
        onPressed: controller.declineRematch,
      );
    }

    return _AmberButton(
      key: _buttonKey,
      icon: Icons.check,
      label: l10n.rematchAccept,
      onPressed: controller.acceptRematch,
    );
  }
}

class _AmberButton extends StatelessWidget {
  const _AmberButton({
    super.key,
    required this._icon,
    required this._label,
    required this._onPressed,
  });

  final IconData _icon;
  final String _label;

  /// Null draws the button disabled — a rematch money play is paused for.
  final VoidCallback? _onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.yellowBright,
        foregroundColor: Palette.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size.fromHeight(32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: AppText.label.copyWith(fontSize: 12, letterSpacing: 0),
      ),
      icon: Icon(_icon, size: 14, color: Palette.onPrimary),
      label: Text(_label),
      onPressed: _onPressed,
    );
  }
}
