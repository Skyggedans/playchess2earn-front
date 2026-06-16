import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

class GameTimesShort extends StatelessWidget {
  const GameTimesShort({
    super.key,
    required this._time,
    required this._timeIncrement,
  });

  final Duration _time;
  final Duration _timeIncrement;

  @override
  Widget build(BuildContext context) {
    final minutes = formatDurationInFractionalMins(_time);
    final increment = _timeIncrement.inSeconds;

    return Text(
      '$minutes+$increment',
      style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
    );
  }
}
