import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';

/// The call to a first move that is due, across the top of the board (EG-733).
///
/// A round is voided against the side that does not move in time
/// (GR-CLOCK-08), and the only word of it was a caption under the board — easy
/// to miss on the one move where missing it costs the round. The player it is
/// due from now has it large, where they are looking.
///
/// Laid over the board rather than above it, so the board does not move when
/// the call comes and goes; what it covers is the far back rank, which nobody
/// plays on move one. It takes no touches — the board is played through it.
///
/// A child of the board's `Stack`. Only the player who has to move is called:
/// the opponent and a spectator read the countdown in `TurnBanner`.
class FirstMoveCall extends HookConsumerWidget {
  const FirstMoveCall({super.key, required this._gameId});

  final String _gameId;

  /// Under this, the seconds turn red.
  static const _urgent = Duration(seconds: 10);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final dueAt = gameState?.pendingFirstMoveDueAt;

    final isCalled =
        gameState != null &&
        dueAt != null &&
        (gameState.status?.isLive ?? false) &&
        !gameState.isSpectator &&
        gameState.currentSide != null &&
        gameState.currentSide == gameState.ownSide;

    final tick = useState(0);

    // Ticks only while the call is up.
    useInterval(
      () => tick.value++,
      isCalled ? const Duration(milliseconds: 250) : Duration.zero,
    );

    if (!isCalled) return const SizedBox.shrink();

    final left = clampedToWindow(
      gameState.firstMoveWindow,
      dueAt.difference(DateTime.now()),
    );

    final isUrgent = left < _urgent;
    final accent = isUrgent ? Palette.red : Palette.yellow;

    return Positioned(
      top: 10,
      left: 10,
      right: 10,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: Palette.navy1.withValues(alpha: 0.92),
              border: Border.all(color: accent, width: 1.5),
              borderRadius: AppRadii.brLg,
            ),
            child: Row(
              mainAxisSize: .min,
              spacing: 12,
              children: [
                Flexible(
                  child: Text(
                    context.t.game.firstMoveCall.title,
                    overflow: .ellipsis,
                    style: AppText.h3.copyWith(
                      fontSize: 20,
                      color: Palette.ink,
                    ),
                  ),
                ),
                Text(
                  formatCountdown(left),
                  style: AppText.h3.copyWith(
                    fontSize: 22,
                    color: accent,
                    // The digits keep their width as they change.
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
