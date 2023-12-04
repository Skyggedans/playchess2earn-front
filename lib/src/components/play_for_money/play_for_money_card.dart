import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/play_for_money/play_for_money.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class PlayForMoneyCard extends StatefulWidget {
  const PlayForMoneyCard({super.key});

  @override
  State<PlayForMoneyCard> createState() => _PlayForMoneyCardState();
}

class _PlayForMoneyCardState extends State<PlayForMoneyCard> {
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
              const GameAmountSection(),
              const GameTimeSection(),
              const WebCamAndMicSection(),
              OpponentRatingSection(
                onGameSideChaged: (gameSide) {},
              ),
              const BetAndStartGameSection(),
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
      padding: const EdgeInsets.all(20),
      child: DefaultTextStyle(
        style: context.theme.textTheme.titleLarge!,
        child: Text(context.l10n.randomPlayCard$title),
      ),
    );
  }
}
