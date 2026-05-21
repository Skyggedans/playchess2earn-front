import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';

class GameTimeLimitIcon extends StatelessWidget {
  const GameTimeLimitIcon({super.key, required this.timeLimit});

  final GameTimeLimit timeLimit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: 20,
      child: Icon(switch (timeLimit) {
        GameTimeLimit.limited => Icons.access_time,
        GameTimeLimit.unlimited => Icons.all_inclusive,
      }),
    );
  }
}
