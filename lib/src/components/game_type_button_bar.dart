import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/types/types.dart';

final _gameTypes = [
  GameType.classic,
  GameType.crazyHouse,
  GameType.chess360,
  GameType.kingOfTheHill,
  GameType.threeCheck,
  GameType.antiChess,
  GameType.atomic,
  GameType.horde,
  GameType.racingKings
];

class GameTypeButtonBar extends StatefulWidget {
  const GameTypeButtonBar({
    super.key,
    required this.onChanged,
  });

  final void Function(GameType gameType) onChanged;

  @override
  State<GameTypeButtonBar> createState() => _GameTypeButtonBarState();
}

class _GameTypeButtonBarState extends State<GameTypeButtonBar> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _gameTypes.length,
      child: ButtonsTabBar(
        buttonMargin: const EdgeInsets.all(4),
        contentPadding: const EdgeInsets.all(10),
        height: 70,
        decoration: BoxDecoration(
          color: context.theme.appColors.activeToggleColor,
          borderRadius: BorderRadius.circular(4),
        ),
        unselectedDecoration: BoxDecoration(
          color: context.theme.appColors.toggleColor,
          borderRadius: BorderRadius.circular(4),
        ),
        tabs: _gameTypes
            .map(
              (gameType) => Tab(
                height: 70,
                child: Center(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GameTypeIcon(
                        gameType: gameType,
                      ),
                      DefaultTextStyle(
                        style: context.theme.textTheme.bodyMedium!.copyWith(
                          color: context.theme.colorScheme.background,
                        ),
                        child: GameTypeText(
                          gameType: gameType,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
        onTap: (index) {
          widget.onChanged(_gameTypes[index]);
        },
      ),
    );
  }
}
