import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameTimesShort extends StatelessWidget {
  const GameTimesShort({
    super.key,
    required this.time,
    required this.timeIncrement,
  });

  final Duration time;
  final Duration timeIncrement;

  @override
  Widget build(BuildContext context) {
    final minutes = formatDurationInFractionalMins(time);
    final increment = timeIncrement.inSeconds;

    return Text(
      '$minutes+$increment',
      style: context.bodyMediumTextStyle!.copyWith(
        color: Colors.white,
      ),
    );
  }
}
