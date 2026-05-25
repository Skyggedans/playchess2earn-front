import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/core/theme/inverted_button_theme.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game.dart';

class GamePage extends StatelessWidget {
  const GamePage({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: .vertical,
      child: Column(
        crossAxisAlignment: .center,
        mainAxisSize: .max,
        children: [
          GameStats(gameId: gameId),
          Row(
            crossAxisAlignment: .start,
            mainAxisSize: .max,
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
                            child: Center(child: Text('Webcam section')),
                          ),
                        ),
                      ),
                      Spacer8(),
                      SizedBox(
                        height: 300,
                        child: Placeholder(
                          child: SizedBox.expand(
                            child: Center(child: Text('Bets section')),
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
                      Board(gameId: gameId),
                      Positioned.fill(child: _BoardOverlay(gameId: gameId)),
                    ],
                  ),
                ),
              ),
              Flexible(
                flex: 1,
                child: Column(
                  children: [
                    // GameChatCard(
                    //   gameId: gameId,
                    // ),
                    GameHistoryCard(gameId: gameId),
                    const Spacer8(),
                    DefaultTextStyle(
                      style: context.bodySmallTextStyle!.copyWith(
                        color: Colors.grey,
                      ),
                      child: const SizedBox(
                        height: 300,
                        child: Placeholder(
                          child: SizedBox.expand(
                            child: Center(child: Text('Chat section')),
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
    );
  }
}

class _BoardOverlay extends ConsumerWidget {
  const _BoardOverlay({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(currentUserProvider);
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));
    final authUser = authUserAsync.value;

    // TODO: maybe create a provider for this?
    final meIsOfferer =
        authUser != null &&
        gameStateAsync.hasValue &&
        gameStateAsync.value != null &&
        gameStateAsync.requireValue.offerNickname == authUser.nickname;

    return gameStateAsync.maybeWhen(
      data: (gameState) => switch (gameState.status) {
        .aborted ||
        .drawn ||
        .finished ||
        .givenUp ||
        .timedOut ||
        .resigned => Container(
          decoration: const BoxDecoration(color: Color.fromRGBO(0, 0, 0, 0.4)),
          child: Column(
            crossAxisAlignment: .center,
            mainAxisAlignment: .center,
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
              const SizedBox(height: 20),
              if (!gameState.isSpectator && !meIsOfferer)
                InvertedButtonTheme(
                  child: Row(
                    mainAxisSize: .min,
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
