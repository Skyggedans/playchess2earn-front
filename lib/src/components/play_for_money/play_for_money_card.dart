import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/play_for_money/play_for_money.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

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
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              BetAndStartGameSection(
                game: game.value,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    // ignore: unused_element
    super.key,
  });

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
