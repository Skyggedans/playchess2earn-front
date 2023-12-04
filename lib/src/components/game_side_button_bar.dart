import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/types/types.dart';

const _gameSides = [
  GameSide.white,
  GameSide.random,
  GameSide.black,
];

class GameSideButtonBar extends StatefulWidget {
  const GameSideButtonBar({
    super.key,
    required this.onChanged,
  });

  final void Function(GameSide gameSide) onChanged;

  @override
  State<GameSideButtonBar> createState() => _GameSideButtonBarState();
}

class _GameSideButtonBarState extends State<GameSideButtonBar> {
  @override
  Widget build(BuildContext context) {
    // buttonMargin * 2 * (button count - 1)
    final marginsPlusInternalPaddings = 4 * 2 * (_gameSides.length - 1);

    return DefaultTabController(
      length: _gameSides.length,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ButtonsTabBar(
            contentPadding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
            height: 70,
            decoration: BoxDecoration(
              color: context.theme.appColors.activeToggleColor,
              borderRadius: BorderRadius.circular(4),
            ),
            unselectedDecoration: BoxDecoration(
              color: context.theme.appColors.toggleColor,
              borderRadius: BorderRadius.circular(4),
            ),
            buttonMargin: const EdgeInsets.all(4),
            tabs: _gameSides
                .map(
                  (gameType) => Tab(
                    iconMargin: const EdgeInsets.all(0),
                    child: SizedBox(
                      width:
                          (constraints.maxWidth - marginsPlusInternalPaddings) /
                              _gameSides.length,
                      child: GameSideIcon(
                        gameSide: gameType,
                      ),
                    ),
                  ),
                )
                .toList(),
            onTap: (index) {
              widget.onChanged(_gameSides[index]);
            },
          );
        },
      ),
    );
  }
}
