import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/src/widgets/spacers.dart';

/// A clock glyph followed by an `HH:MM` rendering of [time].
class Time extends StatelessWidget {
  const Time({super.key, required this.time});

  final Duration time;

  @override
  Widget build(BuildContext context) {
    final hh = time.inHours.toString().padLeft(2, '0');
    final mm = (time.inMinutes % 60).toString().padLeft(2, '0');

    return Row(
      children: [
        const Icon(Icons.watch_later),
        const Spacer6(),
        Text('$hh:$mm'),
      ],
    );
  }
}
