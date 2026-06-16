import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';

class GameTimeLimitIcon extends StatelessWidget {
  const GameTimeLimitIcon({super.key, required this._timeLimit});

  final GameTimeLimit _timeLimit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: 20,
      child: Icon(switch (_timeLimit) {
        .limited => Icons.access_time,
        .unlimited => Icons.all_inclusive,
      }),
    );
  }
}
