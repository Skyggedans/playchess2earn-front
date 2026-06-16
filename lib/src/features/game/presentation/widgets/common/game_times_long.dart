import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

class GameTimesLong extends StatelessWidget {
  const GameTimesLong({
    super.key,
    required this._time,
    required this._timeIncrement,
  });

  final Duration _time;
  final Duration _timeIncrement;

  @override
  Widget build(BuildContext context) {
    final minutes = context.t.common.minutes(
      count: formatDurationInFractionalMins(_time),
    );

    final increment = context.t.common.seconds(count: _timeIncrement.inSeconds);

    return Text(
      '$minutes+$increment',
      style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
    );
  }
}
