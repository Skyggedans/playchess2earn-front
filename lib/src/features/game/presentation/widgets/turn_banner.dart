import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';

/// Whose move it is, said under the board where the mockup puts it.
///
/// The information was already on screen — a pill beside a nickname in the info
/// bar — but the board is where a player is looking, and on a wide layout the
/// bar is a long way from it. Gold and pulsing when the move is yours, quiet
/// when it is not.
///
/// Until both sides have moved in a round with a clock, it counts down to the
/// first move that is due, for both players (GR-CLOCK-08): no clock runs yet,
/// and a side that does not move in time has the round voided against it.
///
/// Deliberately silent about a disconnected opponent, which the mockup also
/// shows here: [OpponentOfflineBanner] already says exactly that a few pixels
/// above, with a countdown and a claim button this banner could not carry.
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
            _clampedTo(
              gameState.firstMoveWindow,
              firstMoveDueAt.difference(DateTime.now()),
            ),
          );

    final label = switch (firstMoveLeft) {
      final left? when isMine => l10n.yourFirstMove(time: left),
      final left? => l10n.theirFirstMove(nickname: nickname, time: left),
      null when isMine => l10n.yourMove,
      null when gameState.isSpectator => l10n.spectating(nickname: nickname),
      null => l10n.thinking(nickname: nickname),
    };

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

/// Never more than the window the server keeps: a device clock that is behind
/// would otherwise show a longer countdown than the round actually has.
Duration _clampedTo(Duration? window, Duration left) =>
    window != null && left > window ? window : left;

extension on GameState {
  /// The first move now due, or null when none is: the frame named a deadline
  /// and fewer than two plies of the round are on the board. The deadline is
  /// kept from the frame that named it, so the ply count is what ends it.
  DateTime? get pendingFirstMoveDueAt =>
      firstMoveDueAt != null && fullMoves < 2 ? firstMoveDueAt : null;
}
