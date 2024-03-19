import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class GameTimeLimitIcon extends StatelessWidget {
  const GameTimeLimitIcon({
    super.key,
    required this.timeLimit,
  });

  final GameTimeLimit timeLimit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: 20,
      child: Icon(switch (timeLimit) {
        GameTimeLimit.limited => MdiIcons.clock,
        GameTimeLimit.unlimited => MdiIcons.infinity,
      }),
    );
  }
}
