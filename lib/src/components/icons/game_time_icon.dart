import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/types/types.dart';

class GameTimeIcon extends StatelessWidget {
  const GameTimeIcon({
    super.key,
    required this.gameTime,
  });

  final GameTime gameTime;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: 20,
      child: Icon(switch (gameTime) {
        GameTime.limited => MdiIcons.infinity,
        GameTime.unlimited => MdiIcons.clock,
      }),
    );
  }
}
