import 'package:collection/collection.dart';
import 'package:flutter/material.dart' hide NavigationBar;
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/game.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class GameHistoryCard extends HookConsumerWidget {
  const GameHistoryCard({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameControllerProvider(gameId));
    final navigatorGameStateAsync =
        ref.watch(gameNavigationControllerProvider(gameId));
    final gameStateFeed = useState(GameStateFeed.realtime);

    // Just for keeping it alive
    ref.watch(bishopNavigatorProvider(gameId));

    return Card(
      color: context.appColors.backgroundSwatch.shade700,
      child: gameStateAsync.maybeWhen(
        data: (gameState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisSize: MainAxisSize.max,
              children: [
                IconButton(
                  icon: const Icon(Icons.cached),
                  onPressed: () {
                    gameStateFeed.value =
                        gameStateFeed.value == GameStateFeed.realtime
                            ? GameStateFeed.history
                            : GameStateFeed.realtime;

                    ref
                        .read(gameStateSwitcherProvider(gameId).notifier)
                        .setFeed(gameStateFeed.value);
                  },
                ),
                const Spacer(),
                NavigationBar(
                  onFirst: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .first(),
                  onPrevious: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .previous(),
                  onNext: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .next(),
                  onLast: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .last(),
                ),
              ],
            ),
            const Divider(),
            Container(
              color: context.appColors.backgroundSwatch.shade800,
              constraints: const BoxConstraints(
                minHeight: 70,
              ),
              padding: const EdgeInsets.all(8),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.start,
                runSpacing: 8,
                runAlignment: WrapAlignment.start,
                spacing: 8,
                children: gameState.history
                    .mapIndexed(
                      (index, move) => navigatorGameStateAsync.maybeWhen(
                        data: (navigatorGameState) => _Move(
                          gameId: gameId,
                          selected: navigatorGameState.lastMove?.number ==
                              move.number,
                          move: move,
                          onMoveSelected: (move) =>
                              _handleMoveSelected(ref, gameState, move),
                        ),
                        orElse: () => _Move(
                          gameId: gameId,
                          move: move,
                          onMoveSelected: (move) =>
                              _handleMoveSelected(ref, gameState, move),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const Divider(),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () async => await ref
                      .read(gameControllerProvider(gameId).notifier)
                      .giveUp(),
                ),
                IconButton(
                  icon: const Icon(Icons.reply),
                  onPressed: () async => await ref
                      .read(gameControllerProvider(gameId).notifier)
                      .offerRevertMove(),
                ),
                IconButton(
                  icon: const Icon(Icons.handshake),
                  onPressed: () async => await ref
                      .read(gameControllerProvider(gameId).notifier)
                      .offerDraw(),
                ),
                IconButton(
                  icon: const Icon(Icons.flag),
                  onPressed: () async => await ref
                      .read(gameControllerProvider(gameId).notifier)
                      .resign(),
                ),
              ],
            ),
          ],
        ),
        orElse: () => const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }

  void _handleMoveSelected(WidgetRef ref, GameState gameState, Move move) {
    final feed = move.number == gameState.lastMove?.number
        ? GameStateFeed.realtime
        : GameStateFeed.history;

    ref.read(gameStateSwitcherProvider(gameId).notifier).setFeed(feed);
  }
}

class _Move extends ConsumerWidget {
  const _Move({
    // ignore: unused_element
    super.key,
    required this.gameId,
    required this.move,
    required this.onMoveSelected,
    this.selected = false,
  });

  final String gameId;
  final Move move;
  final bool selected;
  final void Function(Move move) onMoveSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: selected ? context.primaryColor : Colors.transparent,
      child: InkWell(
        hoverColor: context.primaryColor,
        onTap: () {
          ref
              .read(gameNavigationControllerProvider(gameId).notifier)
              .go(move.number!);

          onMoveSelected(move);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${move.number}. ',
                style: context.bodyLargeTextStyle!.copyWith(
                  color: Colors.grey,
                ),
              ),
              Text(
                move.san ?? '',
                style: context.appText.algebraic.copyWith(
                  color: Colors.white,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
