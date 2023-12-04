import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class BetAndStartGameSection extends StatelessWidget {
  const BetAndStartGameSection({
    // ignore: unused_element
    super.key,
  });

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
                '0',
                style: context.theme.textTheme.titleMedium!,
              ),
              const Icon(
                BoxIcons.bx_dollar_circle,
                size: 20,
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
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
