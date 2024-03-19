import 'package:flutter/material.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class Time extends StatelessWidget {
  const Time({
    super.key,
    required this.time,
  });

  final Duration time;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.watch_later),
        const Spacer6(),
        Text(formatDurationInHhMm(time)),
      ],
    );
  }
}
