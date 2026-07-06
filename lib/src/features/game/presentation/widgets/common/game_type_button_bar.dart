import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_variant_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';

class GameVariantButtonBar extends StatelessWidget {
  const GameVariantButtonBar({super.key, required this._onChanged});

  final void Function(GameVariant gameVariant) _onChanged;

  static const List<GameVariant> _gameVariants = [
    .classic,
    .crazyHouse,
    .chess960,
    .kingOfTheHill,
    .threeCheck,
    .antiChess,
    .atomic,
    .horde,
    .racingKings,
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
                    crossAxisAlignment: .center,
                    children: [
                      GameVariantIcon(variant: gameVariant),
                      DefaultTextStyle(
                        style: context.bodyMediumTextStyle!.copyWith(
                          color: context.colorScheme.surface,
                        ),
                        child: GameVariantText(variant: gameVariant),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
        onTap: (index) {
          _onChanged(_gameVariants[index]);
        },
      ),
    );
  }
}
