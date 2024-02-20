import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameStatsCard extends ConsumerWidget {
  const GameStatsCard({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameControllerProvider(gameId));

    return Card(
      color: context.appColors.backgroundSwatch.shade600,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: switch (gameStateAsync) {
          AsyncData(value: final gameState) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildBet(context, gameState),
                _buildViewers(context, gameState),
                _buildBets(context, gameState),
              ],
            ),
          _ => const Center(
              child: CircularProgressIndicator(),
            ),
        },
      ),
    );
  }

  Widget _buildBet(BuildContext context, GameState gameState) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Boxicons.bx_dollar_circle,
              size: 20,
            ),
            const Spacer6(),
            Text(
              formatMoneyNoTrailingZeroes(gameState.lobbyGame!.bet),
              style: context.bodyMediumTextStyle!.copyWith(
                color: Colors.white,
              ),
            ),
          ],
        ),
        Text(
          context.l10n.gameStats_bet,
          style: context.bodySmallTextStyle!.copyWith(
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildViewers(BuildContext context, GameState gameState) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.person,
              size: 20,
            ),
            const Spacer6(),
            Text(
              gameState.viewers.toString(),
              style: context.bodyMediumTextStyle!.copyWith(
                color: Colors.white,
              ),
            ),
          ],
        ),
        Text(
          context.l10n.gameStats_viewers,
          style: context.bodySmallTextStyle!.copyWith(
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildBets(BuildContext context, GameState gameState) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.person,
              size: 20,
            ),
            const Spacer6(),
            Text(
              gameState.bets.toString(),
              style: context.bodyMediumTextStyle!.copyWith(
                color: Colors.white,
              ),
            ),
          ],
        ),
        Text(
          context.l10n.gameStats_bets,
          style: context.bodySmallTextStyle!.copyWith(
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}
