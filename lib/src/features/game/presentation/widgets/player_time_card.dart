import 'package:blinking_text/blinking_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';

class PlayerTimeCard extends HookConsumerWidget {
  const PlayerTimeCard({
    super.key,
    required this.gameId,
    required this.gameSide,
  });

  final String gameId;
  final GameSide gameSide;

  Duration _getTimeFromGameState(GameState gameState) {
    return gameSide == GameSide.black
        ? gameState.blackPlayerTime
        : gameState.whitePlayerTime;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return SizedBox(
      width: 130,
      child: Card(
        color: gameSide == GameSide.black
            ? context.appColors.backgroundSwatch.shade900
            : context.appColors.backgroundSwatch.shade700,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: gameStateAsync.maybeWhen(
              data: (gameState) {
                final time = _getTimeFromGameState(gameState);
                final since = gameState.timersUpdatedAt ?? DateTime.now();
                final isActive =
                    gameState.status == GameStatus.inProgress &&
                    gameSide == gameState.currentSide;

                return _GameTimer(time: time, since: since, isActive: isActive);
              },
              orElse: () => const CircularProgressIndicator(),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameTimer extends HookWidget {
  const _GameTimer({
    required this.isActive,
    required this.since,
    required this.time,
  });

  final bool isActive;
  final DateTime since;
  final Duration time;

  Widget _buildTime(BuildContext context, Duration time, {bool blink = false}) {
    final hh = (time.inHours).toString().padLeft(2, '0');
    final mm = (time.inMinutes % 60).toString().padLeft(2, '0');
    final ss = (time.inSeconds % 60).toString().padLeft(2, '0');
    final ms = ((time.inMilliseconds - time.inSeconds * 1000) ~/ 100)
        .toString();

    final blinkDuration = Duration(
      milliseconds: time.inSeconds < 10 ? 100 : 500,
    );

    final colon = blink
        ? BlinkText(
            ':',
            beginColor: Colors.white,
            endColor: Colors.grey.shade900,
            duration: blinkDuration,
          )
        : const Text(':');

    final dot = blink
        ? BlinkText(
            '.',
            beginColor: Colors.white,
            endColor: Colors.grey.shade900,
            duration: blinkDuration,
          )
        : const Text('.');

    return DefaultTextStyle(
      style: context.titleLargeTextStyle!.copyWith(
        color: isActive ? Colors.white : context.colorSchemePrimary,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (time.inHours > 0) ...[Text(hh), colon],
          Text(mm),
          colon,
          Text(ss),
          if (time.inSeconds > 0 && time.inSeconds < 10) ...[dot, Text(ms)],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final remainingTime = useState(time);

    useEffect(() {
      remainingTime.value = time;

      return;
    }, [isActive, time]);

    useInterval(
      () {
        if (isActive) {
          final remaining = time - DateTime.now().difference(since);

          remainingTime.value = remaining.isNegative
              ? Duration.zero
              : remaining;
        }
      },
      isActive && remainingTime.value > Duration.zero
          ? Duration(
              milliseconds: remainingTime.value.inSeconds < 10 ? 100 : 500,
            )
          : Duration.zero,
    );

    return _buildTime(
      context,
      remainingTime.value,
      blink: isActive && remainingTime.value > Duration.zero,
    );
  }
}
