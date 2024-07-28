import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class BalanceAndGameVariantSection extends StatelessWidget {
  const BalanceAndGameVariantSection({
    // ignore: unused_element
    super.key,
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.appColors.primarySwatch.shade700,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              border: Border.all(
                color: context.appColors.primarySwatch.shade900,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Column(
                children: [
                  Container(
                    color: context.colorSchemePrimary,
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.balanceCard_yourBalance,
                                style: context.titleMediumTextStyle,
                              ),
                              Text(
                                '\$10.00',
                                style: context.titleMediumTextStyle,
                              ),
                            ],
                          ),
                        ),
                        const _AddFundsButton(),
                      ],
                    ),
                  ),
                  Container(
                    color: context.appColors.primarySwatch.shade700,
                    padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          flex: 8,
                          child:
                              Text(context.l10n.balanceCard_frozenAmount(10)),
                        ),
                        Flexible(
                          flex: 10,
                          child: Text(
                            context.l10n.balanceCard_frozenComment,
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
          GameVariantButtonBar(
            onChanged: (gameVariant) => onGameUpdated(game.copyWith(
              variant: gameVariant,
            )),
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
            backgroundColor: WidgetStatePropertyAll(Colors.transparent),
          ),
          child: Text(
            context.l10n.balanceCard_addFunds,
            style: context.bodyMediumTextStyle!.copyWith(
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
