import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/game/game.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/exceptions/exceptions.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class GamePage extends ConsumerWidget {
  const GamePage({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return switch (gameStateAsync) {
      AsyncLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
      AsyncError(:final error)
          when error is StompException &&
              error.code == StompErrorCode.gameNotFound =>
        Center(
          child: Text(context.l10n.gamePage_gameNotFoundError),
        ),
      AsyncData(value: final gameState) => SingleChildScrollView(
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
                  Flexible(
                    flex: 1,
                    child: DefaultTextStyle(
                      style: context.bodySmallTextStyle!.copyWith(
                        color: Colors.grey,
                      ),
                      child: const Column(
                        children: [
                          SizedBox(
                            height: 150,
                            child: Placeholder(
                              child: SizedBox.expand(
                                child: Center(
                                  child: Text('Webcam section'),
                                ),
                              ),
                            ),
                          ),
                          Spacer8(),
                          SizedBox(
                            height: 300,
                            child: Placeholder(
                              child: SizedBox.expand(
                                child: Center(
                                  child: Text('Bets section'),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Flexible(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Stack(
                        children: [
                          Board(
                            gameId: gameId,
                          ),
                          Positioned.fill(
                            child: _BoardOverlay(
                              gameId: gameId,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Flexible(
                    flex: 1,
                    child: Column(
                      children: [
                        GameHistoryCard(
                          gameId: gameId,
                        ),
                        const Spacer8(),
                        DefaultTextStyle(
                          style: context.bodySmallTextStyle!.copyWith(
                            color: Colors.grey,
                          ),
                          child: const SizedBox(
                            height: 300,
                            child: Placeholder(
                              child: SizedBox.expand(
                                child: Center(
                                  child: Text('Chat section'),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      _ => const SizedBox.shrink(),
    };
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
    final authUserAsync = ref.watch(authControllerProvider);
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    // TODO: maybe create a provider for this?
    final meIsOfferer = authUserAsync.hasValue &&
        gameStateAsync.hasValue &&
        gameStateAsync.value != null &&
        gameStateAsync.requireValue.offerNickname ==
            authUserAsync.requireValue!.nickname;

    return gameStateAsync.maybeWhen(
      data: (gameState) => switch (gameState.status) {
        GameStatus.aborted ||
        GameStatus.drawn ||
        GameStatus.finished ||
        GameStatus.givenUp ||
        GameStatus.timedOut ||
        GameStatus.resigned =>
          Container(
            decoration: const BoxDecoration(
              color: Color.fromRGBO(0, 0, 0, 0.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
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
                const Spacer10(),
                if (gameState.rematchOffered)
                  Text(
                    meIsOfferer
                        ? context.l10n.rematchOfferSent
                        : context.l10n.rematchOffered,
                    style: context.bodySmallTextStyle!.copyWith(
                      color: Colors.white,
                    ),
                  ),
                const SizedBox(
                  height: 20,
                ),
                if (!meIsOfferer)
                  InvertedButtonTheme(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilledButton(
                          onPressed: () => gameState.rematchOffered
                              ? ref
                                  .read(gameControllerProvider(gameId).notifier)
                                  .acceptRematch()
                              : ref
                                  .read(gameControllerProvider(gameId).notifier)
                                  .offerRematch(),
                          child: Text(context.l10n.rematch),
                        ),
                        if (gameState.rematchOffered) ...[
                          const Spacer8(),
                          FilledButton(
                            onPressed: () => ref
                                .read(gameControllerProvider(gameId).notifier)
                                .declineRematch(),
                            child: Text(context.l10n.decline),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        _ => const SizedBox.shrink(),
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
