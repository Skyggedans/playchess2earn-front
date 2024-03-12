import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:flutter/material.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

const _gameSides = [
  GameSideSelection.white,
  GameSideSelection.random,
  GameSideSelection.black,
];

class GameSideButtonBar extends StatelessWidget {
  const GameSideButtonBar({
    super.key,
    required this.gameSideSelection,
    required this.onChanged,
  });

  final GameSideSelection gameSideSelection;
  final void Function(GameSideSelection gameSide) onChanged;

  @override
  Widget build(BuildContext context) {
    // buttonMargin * 2 * (button count - 1)
    final marginsPlusInternalPaddings = 4 * 2 * (_gameSides.length - 1);

    return DefaultTabController(
      initialIndex: _gameSides.indexOf(gameSideSelection),
      length: _gameSides.length,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ButtonsTabBar(
            buttonMargin: const EdgeInsets.all(4),
            contentPadding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
            height: 70,
            decoration: BoxDecoration(
              color: context.appColors.activeToggleColor,
              borderRadius: BorderRadius.circular(4),
            ),
            unselectedDecoration: BoxDecoration(
              color: context.appColors.toggleColor,
              borderRadius: BorderRadius.circular(4),
            ),
            tabs: _gameSides
                .map(
                  (gameSideSelection) => Tab(
                    iconMargin: const EdgeInsets.all(0),
                    child: SizedBox(
                      width:
                          (constraints.maxWidth - marginsPlusInternalPaddings) /
                              _gameSides.length,
                      child: GameSideIcon(
                        gameSide: gameSideSelection,
                      ),
                    ),
                  ),
                )
                .toList(),
            onTap: (index) {
              onChanged(_gameSides[index]);
            },
          );
        },
      ),
    );
  }
}
