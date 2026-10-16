import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';

/// The small Casual / Rated / Youth pill beside an event's name.
///
/// One chip for the whole app, so the schedule, the tournament page and a
/// brand's event rows say the same thing the same way. A class this build
/// cannot name draws nothing: a guessed label is worse than none.
class EventClassChip extends StatelessWidget {
  const EventClassChip(this._eventClass, {super.key});

  final EventClass _eventClass;

  @override
  Widget build(BuildContext context) {
    final t = context.t.common.eventClass;
    final (label, color) = switch (_eventClass) {
      .casual => (t.casual, Palette.inkDim),
      .rated => (t.rated, Palette.yellow),
      .youth => (t.youth, Palette.green),
      .unknown => (null, Palette.inkDim),
    };

    if (label == null) return const SizedBox.shrink();

    return Pill(
      foreground: color,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: Text(label),
    );
  }
}
