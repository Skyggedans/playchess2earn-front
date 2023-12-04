import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameAmountSection extends StatefulWidget {
  const GameAmountSection({
    // ignore: unused_element
    super.key,
    required this.onChangeAmount,
  });

  final void Function(Money amount) onChangeAmount;

  @override
  State<GameAmountSection> createState() => _GameAmountSectionState();
}

class _GameAmountSectionState extends State<GameAmountSection> {
  final _textController = TextEditingController();
  late Money _amount;

  @override
  void initState() {
    super.initState();

    _amount = Money.fromNum(0, code: 'USDT');
    _textController.text = _amount.toString();
  }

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
              SizedBox(
                width: 100,
                child: TextField(
                  controller: _textController,
                  decoration: const InputDecoration(
                    suffixIcon: Icon(
                      BoxIcons.bx_dollar_circle,
                      size: 20,
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp('[0-9.]'))
                  ],
                  onChanged: (value) {
                    setState(() {
                      _amount = Money.parse(value, code: 'USDT');
                      widget.onChangeAmount(_amount);
                    });
                  },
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
          FilledButtonTheme(
            data: FilledButtonThemeData(
              style: context.theme.filledButtonTheme.style!.copyWith(
                iconColor: MaterialStatePropertyAll(
                    context.theme.colorScheme.background),
                backgroundColor: MaterialStateProperty.resolveWith((states) =>
                    states.contains(MaterialState.hovered)
                        ? context.theme.appColors.activeToggleColor
                        : context.theme.appColors.primarySwatch.shade700),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              // mainAxisSize: MainAxisSize.min,
              children: [10, 20, 50, 75, 100]
                  .map(
                    (amount) => FilledButton(
                      onPressed: () {
                        setState(() {
                          _amount = Money.fromNum(amount, code: 'USDT');
                          _textController.text = _amount.toString();
                          widget.onChangeAmount(_amount);
                        });
                      },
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
