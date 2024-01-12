import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/play_for_money/play_for_money.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class PlayForMoneyCard extends HookConsumerWidget {
  const PlayForMoneyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authControllerProvider);

    final game = useState(
      Game.defaults().copyWith(
        creatorNickname: authUser.hasValue && authUser.value != null
            ? authUser.value!.nickname
            : 'Anonymous',
      ),
    );

    return SizedBox(
      width: 400,
      child: InvertedTheme(
        child: Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Title(),
              const Divider(),
              BalanceAndGameTypeSection(
                onGameTypeChanged: (gameType) {
                  game.value = game.value.copyWith(type: gameType);
                },
              ),
              GameAmountSection(
                onChangeAmount: (amount) {
                  game.value = game.value.copyWith(bet: amount);
                },
              ),
              GameTimeSection(
                onChangeGameTimeLimit: (gameTime) {},
                onChangeGameTime: (gameDuration) {
                  game.value = game.value.copyWith(time: gameDuration);
                },
                onChangeGameTimeIncrement: (increment) {},
              ),
              const WebCamAndMicSection(),
              OpponentRatingSection(
                playerRating: 0,
                onGameSideChaged: (gameSide) {
                  game.value = game.value.copyWith(side: gameSide);
                },
                onOpponentRatingRangeChanged: (ratingRange) {
                  game.value = game.value.copyWith(
                    ratingRangeMin: ratingRange.$1,
                    ratingRangeMax: ratingRange.$2,
                  );
                },
              ),
              BetAndStartGameSection(
                bet: game.value.bet,
                onStartGame: () {
                  _handleStartGame(ref, game.value);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleStartGame(WidgetRef ref, Game game) async {
    final lobbyController = ref.read(lobbyControllerProvider.notifier);

    await lobbyController.createGame(game);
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
