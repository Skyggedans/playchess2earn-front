import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/running_games/presentation/controllers/running_games.dart';
import 'package:playchess2earn/src/features/running_games/presentation/widgets/running_game_tile.dart';

class RunningGamesCard extends ConsumerWidget {
  const RunningGamesCard({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runningGamesAsync = ref.watch(runningGamesProvider);

    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: 100,
        maxHeight: MediaQuery.of(context).size.height - 100,
        maxWidth: 400,
      ),
      child: Card(
        clipBehavior: .antiAlias,
        color: context.appColors.backgroundSwatch.shade600,
        elevation: 6,
        shadowColor: Colors.black,
        child: Column(
          mainAxisSize: .min,
          children: [
            runningGamesAsync.maybeWhen(
              data: (gameStates) {
                return gameStates.isNotEmpty
                    ? Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: gameStates.length,
                          itemBuilder: (context, index) => RunningGameTile(
                            gameState: gameStates[index],
                            color: index % 2 == 0
                                ? context.appColors.backgroundSwatch.shade700
                                : context.appColors.backgroundSwatch.shade800,
                          ),
                        ),
                      )
                    : _buildEmptyText(context);
              },
              loading: () => _buildLoading(context),
              orElse: () => _buildEmptyText(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return const SizedBox(
      height: 100,
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildEmptyText(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Center(
        child: Text(
          context.t.runningGames.runningGamesCard.empty,
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.grey),
        ),
      ),
    );
  }
}
