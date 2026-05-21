import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

class GameTimesLong extends StatelessWidget {
  const GameTimesLong({
    super.key,
    required this.time,
    required this.timeIncrement,
  });

  final Duration time;
  final Duration timeIncrement;

  @override
  Widget build(BuildContext context) {
    final minutes = context.l10n.minutes(formatDurationInFractionalMins(time));
    final increment = context.l10n.seconds(timeIncrement.inSeconds);

    return Text(
      '$minutes+$increment',
      style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
    );
  }
}
