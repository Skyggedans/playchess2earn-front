import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameAmountSection extends StatelessWidget {
  const GameAmountSection({
    // ignore: unused_element
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.theme.appColors.primarySwatch.shade500,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.gameAmountCard$title,
            style: context.theme.textTheme.titleMedium,
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.gameAmountCard$setAmountForStartGame,
                  style: context.theme.textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(
                width: 100,
                child: TextField(
                  decoration: InputDecoration(
                    suffixIcon: Icon(
                      BoxIcons.bx_dollar_circle,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Text(context.l10n.gameAmountCard$orChooseQuickBet),
          const SizedBox(
            height: 10,
          ),
          Theme(
            data: context.theme.copyWith(
              filledButtonTheme: FilledButtonThemeData(
                style: context.theme.filledButtonTheme.style!.copyWith(
                  iconColor: MaterialStatePropertyAll(
                      context.theme.colorScheme.background),
                  backgroundColor: MaterialStateProperty.resolveWith((states) =>
                      states.contains(MaterialState.hovered)
                          ? context.theme.appColors.activeToggleColor
                          : context.theme.appColors.primarySwatch.shade700),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              // mainAxisSize: MainAxisSize.min,
              children: [10, 20, 50, 75, 100]
                  .map(
                    (amount) => FilledButton(
                      onPressed: () {},
                      child: Text(amount.toString()),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
