import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';

/// The mirror of the connection-lost cover, for the player still at the board:
/// the opponent's session is down, their clock is running, and when their grace
/// window ends the game is settled in this player's favour.
///
/// The claim button is not what decides the game — the server settles it on its
/// own within the second — it just brings that moment forward for the player who
/// is sitting there watching a clock.
class OpponentOfflineBanner extends HookConsumerWidget {
  const OpponentOfflineBanner({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final presence = ref.watch(gamePresenceFeedProvider(_gameId)).value;
    final ownSide = gameState?.ownSide;

    final now = useState(DateTime.now());

    useEffect(() {
      final timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        now.value = DateTime.now();
      });

      return timer.cancel;
    }, const []);

    // Only a player of a live game, and only while their own connection is up —
    // a client that is itself offline is showing its own cover instead, and its
    // presence data is stale anyway.
    if (gameState == null ||
        presence == null ||
        ownSide == null ||
        gameState.isSpectator ||
        !(gameState.status?.isLive ?? false) ||
        !ref.watch(gameConnectionProvider(_gameId)).isOnline ||
        presence.isOnline(ownSide.opposite)) {
      return const SizedBox.shrink();
    }

    final deadline = presence.forfeitDeadline;
    final left = deadline?.difference(now.value);
    final isClaimable = left != null && !left.isNegative;

    return Padding(
      // Its own spacing: the banner is invisible most of the time, and a gap
      // from the parent's spacing would leave a hole above the board.
      padding: const EdgeInsets.only(top: AppSpacing.gap),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          crossAxisAlignment: .center,
          spacing: 14,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Palette.yellow,
              ),
            ),
            Expanded(
              child: _OpponentOfflineText(gameState: gameState, timeLeft: left),
            ),
            _ClaimButton(
              gameId: _gameId,
              timeLeft: isClaimable ? left : null,
              prize: _prize(gameState),
            ),
          ],
        ),
      ),
    );
  }
}

/// A rate of 1 == 10 000 basis points.
const _bpsScale = 10000;

/// What lands on the winner's balance: the loser's stake, less the platform's
/// cut. Null when there is nothing staked or the frame didn't carry the rate.
Money? _prize(GameState gameState) {
  final stake = gameState.lobbyGame?.bet;
  final rakeBps = gameState.settlementRakeBps;

  if (stake == null || stake.isZero || rakeBps == null) return null;

  return stake - stake * (rakeBps / _bpsScale);
}

class _OpponentOfflineText extends StatelessWidget {
  const _OpponentOfflineText({required this.gameState, required this.timeLeft});

  final GameState gameState;
  final Duration? timeLeft;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.connection.opponentOffline;
    final stake = gameState.lobbyGame?.bet;
    final hasStake = stake != null && !stake.isZero;
    final opponent =
        (gameState.ownSide == .white
            ? gameState.blackPlayerNickname
            : gameState.whitePlayerNickname) ??
        '';

    final prize = _prize(gameState);
    final left = timeLeft;
    final outcome = left == null
        ? l10n.noDeadline
        : left.isNegative
        ? l10n.settling
        : prize == null
        ? l10n.winIn(time: formatCountdown(left))
        : l10n.winInWithAmount(
            time: formatCountdown(left),
            amount: formatMoneyNoTrailingZeroes(prize),
          );

    return Text.rich(
      TextSpan(
        children: [
          if (hasStake) ...[
            TextSpan(text: l10n.lead, style: AppText.bodyBold),
            WidgetSpan(
              alignment: .middle,
              child: CoinAmount(
                amount: formatMoneyNoTrailingZeroes(stake),
                size: 13,
              ),
            ),
            TextSpan(
              text: l10n.leadTail(opponent: opponent),
              style: AppText.bodyBold,
            ),
          ] else
            TextSpan(
              text: l10n.leadCasual(opponent: opponent),
              style: AppText.bodyBold,
            ),
          TextSpan(text: ' ${l10n.rule}', style: AppText.bodyDim),
          TextSpan(text: outcome, style: AppText.bodyDim),
        ],
      ),
    );
  }
}

/// Locked with the remaining time on it until the grace window ends, then the
/// gold action — the same shape as the mockup's claim button.
class _ClaimButton extends HookConsumerWidget {
  const _ClaimButton({
    required this.gameId,
    required this.timeLeft,
    required this.prize,
  });

  final String gameId;
  final Duration? timeLeft;
  final Money? prize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.connection.opponentOffline;
    final left = timeLeft;
    final isClaiming = useState(false);

    if (left != null) {
      return GhostButton(
        onPressed: null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          l10n.claimAvailableIn(time: formatCountdown(left)),
          style: AppText.captionStrong,
        ),
      );
    }

    return GoldButton(
      onPressed: isClaiming.value
          ? null
          : () async {
              isClaiming.value = true;

              try {
                await ref
                    .read(gameControllerProvider(gameId).notifier)
                    .claimForfeit();
              } finally {
                if (context.mounted) isClaiming.value = false;
              }
            },
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisSize: .min,
        spacing: 7,
        children: [
          Text(l10n.claimWin, style: AppText.captionStrong),
          if (prize != null)
            CoinAmount(
              amount: formatMoneyNoTrailingZeroes(prize!),
              size: 13,
              color: Palette.onPrimary,
            ),
        ],
      ),
    );
  }
}
