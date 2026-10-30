import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/running_games/presentation/controllers/running_games.dart';
import 'package:playchess2earn/src/features/running_games/presentation/widgets/running_game_tile.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

class RunningGamesCard extends ConsumerWidget {
  const RunningGamesCard({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runningGamesAsync = ref.watch(runningGamesProvider);
    final count = runningGamesAsync.value?.length ?? 0;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height - 100,
      ),
      child: DropdownCard(
        width: 330,
        title: context.t.runningGames.runningGamesCard.title,
        trailing: Text(
          context.t.runningGames.runningGamesCard.active(count: count),
          style: AppText.caption,
        ),
        // DropdownCard makes its child flexible itself (EG-666), so the list
        // is capped by the ConstrainedBox above without a second Flexible —
        // which, nested inside the card's, would not be a Flex child at all.
        child: runningGamesAsync.maybeWhen(
          data: (gameStates) => gameStates.isNotEmpty
              ? ListView.separated(
                  shrinkWrap: true,
                  itemCount: gameStates.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 6),
                  itemBuilder: (context, index) =>
                      RunningGameTile(gameState: gameStates[index]),
                )
              : const _EmptyText(),
          loading: () => const _Loading(),
          orElse: () => const _EmptyText(),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 100,
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText();

  @override
  Widget build(BuildContext context) {
    return EmptyState.line(
      context.t.runningGames.runningGamesCard.empty,
      padding: const EdgeInsets.all(26),
    );
  }
}
