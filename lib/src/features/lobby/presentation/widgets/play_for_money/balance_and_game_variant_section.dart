import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';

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
                            crossAxisAlignment: .start,
                            children: [
                              Text(
                                context.t.lobby.balanceCard.yourBalance,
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
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        Flexible(
                          flex: 8,
                          child: Text(
                            context.t.lobby.balanceCard.frozenAmount(
                              amount: 10,
                            ),
                          ),
                        ),
                        Flexible(
                          flex: 10,
                          child: Text(
                            context.t.lobby.balanceCard.frozenComment,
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
          const SizedBox(height: 10),
          GameVariantButtonBar(
            onChanged: (gameVariant) =>
                onGameUpdated(game.copyWith(variant: gameVariant)),
          ),
        ],
      ),
    );
  }
}

class _AddFundsButton extends StatelessWidget {
  const _AddFundsButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        gradient: LinearGradient(
          colors: [Color(0xff4771f5), Color(0xff7939d9)],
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
            context.t.lobby.balanceCard.addFunds,
            style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
