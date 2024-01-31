import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/context_extension.dart';

class GameVariantButtonBar extends StatelessWidget {
  const GameVariantButtonBar({
    super.key,
    required this.onChanged,
  });

  final void Function(GameVariant gameVariant) onChanged;

  static const _gameVariants = [
    GameVariant.classic,
    GameVariant.crazyHouse,
    GameVariant.chess360,
    GameVariant.kingOfTheHill,
    GameVariant.threeCheck,
    GameVariant.antiChess,
    GameVariant.atomic,
    GameVariant.horde,
    GameVariant.racingKings
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _gameVariants.length,
      child: ButtonsTabBar(
        buttonMargin: const EdgeInsets.all(4),
        contentPadding: const EdgeInsets.all(10),
        height: 70,
        decoration: BoxDecoration(
          color: context.appColors.activeToggleColor,
          borderRadius: BorderRadius.circular(4),
        ),
        unselectedDecoration: BoxDecoration(
          color: context.appColors.toggleColor,
          borderRadius: BorderRadius.circular(4),
        ),
        tabs: _gameVariants
            .map(
              (gameVariant) => Tab(
                height: 70,
                child: Center(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GameVariantIcon(
                        gameVariant: gameVariant,
                      ),
                      DefaultTextStyle(
                        style: context.bodyMediumTextStyle!.copyWith(
                          color: context.colorScheme.background,
                        ),
                        child: GameVariantText(
                          gameVariant: gameVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
        onTap: (index) {
          onChanged(_gameVariants[index]);
        },
      ),
    );
  }
}
