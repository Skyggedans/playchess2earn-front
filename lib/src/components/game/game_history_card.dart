import 'package:collection/collection.dart';
import 'package:flutter/material.dart' hide NavigationBar;
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class GameHistoryCard extends ConsumerWidget {
  const GameHistoryCard({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameControllerProvider(gameId));

    return Card(
      color: context.appColors.backgroundSwatch.shade700,
      child: gameStateAsync.maybeWhen(
        data: (gameState) => Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.max,
              children: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {},
                ),
                const Spacer(),
                NavigationBar(
                  onFirst: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .previous(),
                  onPrevious: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .previous(),
                  onNext: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .next(),
                  onLast: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .next(),
                ),
              ],
            ),
            const Divider(),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.appColors.backgroundSwatch.shade800,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Wrap(
                spacing: 10,
                runAlignment: WrapAlignment.start,
                crossAxisAlignment: WrapCrossAlignment.start,
                children: gameState.history
                    .mapIndexed(
                      (index, move) => _Move(
                        gameId: gameId,
                        index: index,
                        move: move,
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
        orElse: () => const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}

class _Move extends ConsumerWidget {
  const _Move({
    super.key,
    required this.gameId,
    required this.index,
    required this.move,
  });

  final String gameId;
  final int index;
  final Move move;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        hoverColor: context.primaryColor,
        onTap: () =>
            ref.read(gameNavigationControllerProvider(gameId).notifier).next(),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(
              '${index + 1}. ',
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
          ]),
        ),
      ),
    );
  }
}
