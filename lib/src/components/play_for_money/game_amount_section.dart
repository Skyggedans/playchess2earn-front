import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameAmountSection extends HookWidget {
  const GameAmountSection({
    // ignore: unused_element
    super.key,
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  @override
  Widget build(BuildContext context) {
    final amount = useState(Money.fromNum(0, code: 'USDT'));
    final textController =
        useTextEditingController(text: amount.value.toString());

    useEffect(() {
      textController.text = amount.value.toString();

      return null;
    }, [amount.value]);

    return Container(
      color: context.appColors.primarySwatch.shade500,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.gameAmountCard_title,
            style: context.titleMediumTextStyle,
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.gameAmountCard_setAmountForStartGame,
                  style: context.bodyMediumTextStyle!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: TextField(
                  controller: textController,
                  decoration: const InputDecoration(
                    suffixIcon: Icon(
                      Boxicons.bx_dollar_circle,
                      size: 20,
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
                  ],
                  onChanged: (value) {
                    amount.value = Money.parse(value, code: 'USDT');

                    onGameUpdated(game.copyWith(
                      bet: amount.value,
                    ));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Text(context.l10n.gameAmountCard_orChooseQuickBet),
          const SizedBox(
            height: 10,
          ),
          FilledButtonTheme(
            data: FilledButtonThemeData(
              style: context.theme.filledButtonTheme.style!.copyWith(
                iconColor: MaterialStatePropertyAll(context.backgroundColor),
                backgroundColor: MaterialStateProperty.resolveWith((states) =>
                    states.contains(MaterialState.hovered)
                        ? context.appColors.activeToggleColor
                        : context.appColors.primarySwatch.shade700),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              // mainAxisSize: MainAxisSize.min,
              children: [10, 20, 50, 75, 100]
                  .map(
                    (selectedAmount) => FilledButton(
                      onPressed: () {
                        amount.value =
                            Money.fromNum(selectedAmount, code: 'USDT');

                        onGameUpdated(game.copyWith(
                          bet: amount.value,
                        ));
                      },
                      child: Text(selectedAmount.toString()),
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
