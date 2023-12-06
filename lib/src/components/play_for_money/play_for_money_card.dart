import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/components/play_for_money/play_for_money.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class PlayForMoneyCard extends ConsumerStatefulWidget {
  const PlayForMoneyCard({super.key});

  @override
  ConsumerState<PlayForMoneyCard> createState() => _PlayForMoneyCardState();
}

class _PlayForMoneyCardState extends ConsumerState<PlayForMoneyCard> {
  late Money _bet;

  @override
  void initState() {
    super.initState();

    // FIXME: just for initial currency registration
    // ignore: unused_local_variable
    final currencies = ref.read(currenciesProvider);

    _bet = Money.fromNum(0, code: 'USDT');
  }

  @override
  Widget build(BuildContext context) {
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
                onGameTypeChanged: (gameType) {},
              ),
              GameAmountSection(
                onChangeAmount: (amount) {
                  setState(() {
                    _bet = amount;
                  });
                },
              ),
              GameTimeSection(
                onChangeGameTime: (gameTime) {},
                onChangeGameDuration: (gameDuration) {},
              ),
              const WebCamAndMicSection(),
              OpponentRatingSection(
                playerRating: 0,
                onGameSideChaged: (gameSide) {},
                onOpponentRatingRangeChanged: (ratingRange) {},
              ),
              BetAndStartGameSection(
                bet: _bet,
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
        style: context.theme.textTheme.titleMedium!,
        child: Text(context.l10n.randomPlayCard$title),
      ),
    );
  }
}
