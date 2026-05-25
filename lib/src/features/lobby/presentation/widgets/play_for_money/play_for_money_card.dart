import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/inverted_theme.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/balance_and_game_variant_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/bet_and_start_game_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/game_amount_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/game_time_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/opponent_rating_section.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/play_for_money/webcam_and_mic_section.dart';

class PlayForMoneyCard extends HookConsumerWidget {
  const PlayForMoneyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = useState(Game.defaults());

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
                game: game.value,
                onGameUpdated: (updatedGame) {
                  game.value = updatedGame;
                },
              ),
              GameAmountSection(
                game: game.value,
                onGameUpdated: (updatedGame) {
                  game.value = updatedGame;
                },
              ),
              GameTimeSection(
                game: game.value,
                onGameUpdated: (updatedGame) {
                  game.value = updatedGame;
                },
              ),
              WebCamAndMicSection(
                game: game.value,
                onGameUpdated: (updatedGame) {
                  game.value = updatedGame;
                },
              ),
              OpponentRatingSection(
                game: game.value,
                onGameUpdated: (updatedGame) {
                  game.value = updatedGame;
                },
              ),
              BetAndStartGameSection(game: game.value),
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
