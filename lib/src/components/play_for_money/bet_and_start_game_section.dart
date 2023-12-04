import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class BetAndStartGameSection extends StatefulWidget {
  const BetAndStartGameSection({
    // ignore: unused_element
    super.key,
    required this.bet,
  });

  final Money bet;

  @override
  State<BetAndStartGameSection> createState() => _BetAndStartGameSectionState();
}

class _BetAndStartGameSectionState extends State<BetAndStartGameSection> {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.theme.appColors.primarySwatch.shade800,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.randomPlayCard_yourBet,
                  style: context.theme.textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                widget.bet.toString(),
                style: context.theme.textTheme.titleMedium!,
              ),
              const Spacer6(),
              const Icon(
                BoxIcons.bx_dollar_circle,
                size: 20,
              ),
            ],
          ),
          const Spacer10(),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: () {},
              style: context.theme.filledButtonTheme.style!.copyWith(
                backgroundColor: MaterialStatePropertyAll(
                  context.theme.appColors.backgroundSwatch.shade700,
                ),
                foregroundColor: const MaterialStatePropertyAll(Colors.white),
              ),
              child: Text(context.l10n.randomPlayCard$startBattle),
            ),
          ),
        ],
      ),
    );
  }
}
