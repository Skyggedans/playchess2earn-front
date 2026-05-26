import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/inverted_theme.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/balance_and_game_variant_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/bet_and_start_game_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/game_amount_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/game_time_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/opponent_rating_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/webcam_and_mic_section.dart';

class PlayForMoneyCard extends ConsumerWidget {
  const PlayForMoneyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(newGameDraftProvider);
    final draft = ref.read(newGameDraftProvider.notifier);

    return SizedBox(
      width: 400,
      child: InvertedTheme(
        child: Card(
          color: context.colorSchemePrimary,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              const _Title(),
              const Divider(),
              BalanceAndGameVariantSection(
                game: game,
                onGameUpdated: draft.update,
              ),
              GameAmountSection(game: game, onGameUpdated: draft.update),
              GameTimeSection(game: game, onGameUpdated: draft.update),
              WebCamAndMicSection(game: game, onGameUpdated: draft.update),
              OpponentRatingSection(game: game, onGameUpdated: draft.update),
              BetAndStartGameSection(game: game),
            ],
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: DefaultTextStyle(
        style: context.titleMediumTextStyle!,
        child: Text(context.l10n.randomPlayCard_title),
      ),
    );
  }
}
