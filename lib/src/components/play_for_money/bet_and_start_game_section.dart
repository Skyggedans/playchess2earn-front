import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class BetAndStartGameSection extends StatelessWidget {
  const BetAndStartGameSection({
    // ignore: unused_element
    super.key,
    required this.bet,
    required this.onStartGame,
  });

  final Money bet;
  final void Function() onStartGame;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.appColors.primarySwatch.shade800,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.randomPlayCard_yourBet,
                  style: context.bodyMediumTextStyle!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                bet.toString(),
                style: context.titleMediumTextStyle!,
              ),
              const Spacer6(),
              const Icon(
                Boxicons.bx_dollar_circle,
                size: 20,
              ),
            ],
          ),
          const Spacer10(),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: onStartGame,
              style: context.theme.filledButtonTheme.style!.copyWith(
                backgroundColor: MaterialStatePropertyAll(
                  context.appColors.backgroundSwatch.shade700,
                ),
                foregroundColor: const MaterialStatePropertyAll(Colors.white),
              ),
              child: Text(context.l10n.randomPlayCard_startBattle),
            ),
          ),
        ],
      ),
    );
  }
}
