import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';

/// A first move's countdown, said under the board.
///
/// Until both sides have moved in a round with a clock, it counts down to the
/// first move that is due, for both players (GR-CLOCK-08): no clock runs yet,
/// and a side that does not move in time has the round voided against it.
/// Kept here rather than moved into the players' strips with the rest of
/// whose move it is (EG-809): it carries a running timer and a sentence that
/// names the deadline, which a strip has no room for.
///
/// Otherwise silent: the strip of the player to move is lit and says so, and
/// a disconnected opponent is [OpponentOfflineBanner]'s, a few pixels above.
class TurnBanner extends HookConsumerWidget {
  const TurnBanner({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final side = gameState?.currentSide;
    final firstMoveDueAt = gameState?.pendingFirstMoveDueAt;
    final tick = useState(0);

    // Ticks only while a first move is counting down.
    useInterval(
      () => tick.value++,
      firstMoveDueAt == null
          ? Duration.zero
          : const Duration(milliseconds: 250),
    );

    if (gameState == null ||
        side == null ||
        !(gameState.status?.isLive ?? false)) {
      return const SizedBox.shrink();
    }

    final l10n = context.t.game.turnBanner;
    final isMine = !gameState.isSpectator && side == gameState.ownSide;

    final nickname =
        (side == .white
            ? gameState.whitePlayerNickname
            : gameState.blackPlayerNickname) ??
        '';

    final firstMoveLeft = firstMoveDueAt == null
        ? null
        : formatCountdown(
            clampedToWindow(
              gameState.firstMoveWindow,
              firstMoveDueAt.difference(DateTime.now()),
            ),
          );

    // Whose move it is, once no first move is counting down, is the strips'.
    if (firstMoveLeft == null) return const SizedBox.shrink();

    final label = isMine
        ? l10n.yourFirstMove(time: firstMoveLeft)
        : l10n.theirFirstMove(nickname: nickname, time: firstMoveLeft);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isMine ? Palette.yellowFill16 : Palette.navyPanel,
            borderRadius: AppRadii.brLg,
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: 8,
            children: [
              if (isMine) const PulsingDot(color: Palette.yellow, size: 9),
              Text(
                label,
                style: AppText.captionStrong.copyWith(
                  color: isMine ? Palette.yellow : Palette.inkDim,
                  // The countdown's digits keep their width as they change.
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
