import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/game/game.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class GamePage extends StatelessWidget {
  const GamePage({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          GameStats(
            gameId: gameId,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              const Flexible(
                flex: 1,
                child: Placeholder(),
              ),
              Flexible(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Stack(
                    // fit: StackFit.expand,
                    children: [
                      Board(
                        gameId: gameId,
                      ),
                      _BoardOverlay(
                        gameId: gameId,
                      ),
                    ],
                  ),
                ),
              ),
              Flexible(
                flex: 1,
                child: GameHistoryCard(
                  gameId: gameId,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BoardOverlay extends ConsumerWidget {
  const _BoardOverlay({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) => switch (gameState.status) {
        GameStatus.aborted ||
        GameStatus.drawn ||
        GameStatus.finished ||
        GameStatus.givenUp ||
        GameStatus.timedOut ||
        GameStatus.resigned =>
          Container(
            // constraints: const BoxConstraints.tightForFinite(),
            decoration: const BoxDecoration(
              color: Color.fromRGBO(0, 0, 0, 0.4),
            ),
            child: Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.thanksForTheGame,
                    style: context.titleLargeTextStyle,
                  ),
                  const Spacer10(),
                  GameEndingText(
                    gameState: gameState,
                    style: context.bodySmallTextStyle!.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  InvertedButtonTheme(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilledButton(
                          onPressed: () {},
                          child: Text(context.l10n.rematch),
                        ),
                        if (false) ...[
                          const Spacer8(),
                          FilledButton(
                            onPressed: () {},
                            child: Text(context.l10n.decline),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        _ => const SizedBox.shrink(),
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
