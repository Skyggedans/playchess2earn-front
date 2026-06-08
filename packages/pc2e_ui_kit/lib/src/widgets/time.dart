import 'package:flutter/material.dart';

/// A clock glyph followed by an `HH:MM` rendering of [time].
class Time extends StatelessWidget {
  const Time({super.key, required this.time});

  final Duration time;

  @override
  Widget build(BuildContext context) {
    final hh = time.inHours.toString().padLeft(2, '0');
    final mm = (time.inMinutes % 60).toString().padLeft(2, '0');

    return Row(
      spacing: 6,
      children: [
        const Icon(Icons.watch_later),
        Text('$hh:$mm'),
      ],
    );
  }
}
