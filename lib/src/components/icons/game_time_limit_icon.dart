import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class GameTimeLimitIcon extends StatelessWidget {
  const GameTimeLimitIcon({
    super.key,
    required this.gameTime,
  });

  final GameTimeLimit gameTime;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: 20,
      child: Icon(switch (gameTime) {
        GameTimeLimit.limited => MdiIcons.clock,
        GameTimeLimit.unlimited => MdiIcons.infinity,
      }),
    );
  }
}
