import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

class Time extends StatelessWidget {
  const Time({super.key, required this.time});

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
