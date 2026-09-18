import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Whose move it is, said under the board where the mockup puts it.
///
/// The information was already on screen — a pill beside a nickname in the info
/// bar — but the board is where a player is looking, and on a wide layout the
/// bar is a long way from it. Gold and pulsing when the move is yours, quiet
/// when it is not.
///
/// Deliberately silent about a disconnected opponent, which the mockup also
/// shows here: [OpponentOfflineBanner] already says exactly that a few pixels
/// above, with a countdown and a claim button this banner could not carry.
class TurnBanner extends ConsumerWidget {
  const TurnBanner({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final side = gameState?.currentSide;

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

    final label = isMine
        ? l10n.yourMove
        : gameState.isSpectator
        ? l10n.spectating(nickname: nickname)
        : l10n.thinking(nickname: nickname);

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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
