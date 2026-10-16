import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';

/// The small Casual / Rated / Youth pill beside an event's name.
class EventClassChip extends StatelessWidget {
  const EventClassChip(this._eventClass, {super.key});

  // The stub draws nothing yet.
  // ignore: unused_field
  final EventClass _eventClass;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
