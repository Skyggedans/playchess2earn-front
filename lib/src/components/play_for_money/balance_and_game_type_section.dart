import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/types/types.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class BalanceAndGameTypeSection extends StatelessWidget {
  const BalanceAndGameTypeSection({
    // ignore: unused_element
    super.key,
    required this.onGameTypeChanged,
  });

  final void Function(GameType gameType) onGameTypeChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.theme.appColors.primarySwatch.shade700,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              border: Border.all(
                color: context.theme.appColors.primarySwatch.shade900,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Column(
                children: [
                  Container(
                    color: context.theme.primaryColor,
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.balanceCard$yourBalance,
                                style: context.theme.textTheme.titleMedium,
                              ),
                              Text(
                                '\$10.00',
                                style: context.theme.textTheme.titleMedium,
                              ),
                            ],
                          ),
                        ),
                        const _AddFundsButton(),
                      ],
                    ),
                  ),
                  Container(
                    color: context.theme.appColors.primarySwatch.shade700,
                    padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          flex: 8,
                          child:
                              Text(context.l10n.balanceCard$frozenAmount(10)),
                        ),
                        Flexible(
                          flex: 10,
                          child: Text(
                            context.l10n.balanceCard$frozenComment,
                            maxLines: 2,
                            style: context.labelMediumTextStyle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(
            height: 10,
          ),
          GameTypeButtonBar(
            onChanged: onGameTypeChanged,
          ),
        ],
      ),
    );
  }
}

class _AddFundsButton extends StatelessWidget {
  const _AddFundsButton({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        gradient: LinearGradient(
          colors: [
            Color(0xff4771f5),
            Color(0xff7939d9),
          ],
        ),
      ),
      child: SizedBox(
        height: 50,
        child: FilledButton(
          onPressed: () {},
          style: const ButtonStyle(
            backgroundColor: MaterialStatePropertyAll(Colors.transparent),
          ),
          child: Text(
            context.l10n.balanceCard$addFunds,
            style: context.theme.textTheme.bodyMedium!.copyWith(
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
