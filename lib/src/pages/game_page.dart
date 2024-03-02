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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GameStats(
            gameId: gameId,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: SizedBox(
                  height: 500,
                  width: 500,
                  child: Stack(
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
              SizedBox(
                width: 400,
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
        GameStatus.drawn => Container(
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
                    style: context.bodySmallTextStyle,
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  InvertedTheme(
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
