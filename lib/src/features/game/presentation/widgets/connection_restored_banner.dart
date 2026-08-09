import 'package:flutter/material.dart';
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
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';

/// Shown once the connection comes back: the stake never moved, here is how
/// long you were away and what it cost you on the clock.
///
/// Renders nothing when there is nothing to announce — the player was never
/// offline, or has already acknowledged it.
class ConnectionRestoredBanner extends ConsumerWidget {
  const ConnectionRestoredBanner({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.connection.restored;
    final connection = ref.watch(gameConnectionProvider(_gameId));
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final offlineFor = connection.lastOfflineFor;

    if (!connection.isRestoredNoticeVisible ||
        offlineFor == null ||
        gameState == null) {
      return const SizedBox.shrink();
    }

    final stake = gameState.lobbyGame?.bet;
    final hasStake = stake != null && !stake.isZero;

    return Padding(
      // Its own spacing: the banner is invisible most of the time, and a gap
      // from the parent's spacing would leave a hole above the board.
      padding: const EdgeInsets.only(top: AppSpacing.gap),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.greenFill16,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.green.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: .center,
          spacing: 14,
          children: [
            const GlyphBadge(
              icon: Icons.check,
              background: Palette.greenFill16,
              foreground: Palette.green,
            ),
            Expanded(
              child: _RestoredText(
                stake: hasStake ? stake : null,
                offlineFor: offlineFor,
                gameState: gameState,
              ),
            ),
            GhostButton(
              onPressed: () => ref
                  .read(gameConnectionProvider(_gameId).notifier)
                  .dismissRestoredNotice(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(l10n.gotIt, style: AppText.captionStrong),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestoredText extends StatelessWidget {
  const _RestoredText({
    required this.stake,
    required this.offlineFor,
    required this.gameState,
  });

  final Money? stake;
  final Duration offlineFor;
  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.connection.restored;
    final amount = stake;
    final opponent = gameState.ownSide == .white
        ? gameState.blackPlayerNickname
        : gameState.whitePlayerNickname;

    final ownClock = _ownClock(gameState);

    return Text.rich(
      TextSpan(
        children: [
          if (amount != null) ...[
            TextSpan(text: l10n.lead, style: AppText.bodyBold),
            WidgetSpan(
              alignment: .middle,
              child: CoinAmount(
                amount: formatMoneyNoTrailingZeroes(amount),
                size: 13,
              ),
            ),
            TextSpan(text: l10n.leadTail, style: AppText.bodyBold),
          ] else
            TextSpan(text: l10n.leadCasual, style: AppText.bodyBold),
          TextSpan(
            text: ownClock == null
                ? ' ${l10n.offlineForNoClock(duration: formatCountdown(offlineFor))}'
                : ' ${l10n.offlineFor(duration: formatCountdown(offlineFor), clock: formatCountdown(ownClock))}',
            style: AppText.bodyDim,
          ),
          if (opponent != null)
            TextSpan(
              text: l10n.opponentNotified(opponent: opponent),
              style: AppText.bodyDim,
            ),
        ],
      ),
    );
  }

  /// This player's remaining time, or null on an unlimited game — there is no
  /// clock to have run down while they were away.
  Duration? _ownClock(GameState gameState) {
    if (gameState.lobbyGame?.timeLimit != GameTimeLimit.limited) return null;

    return gameState.ownSide == .white
        ? gameState.whitePlayerTime
        : gameState.blackPlayerTime;
  }
}
