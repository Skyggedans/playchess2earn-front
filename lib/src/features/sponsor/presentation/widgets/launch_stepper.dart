import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/integration/controllers.dart';

/// Where the brand is in the seven-step launch.
///
/// Seven dots, but only two of them are steps this feature owns: the design's
/// storyboard opens on the lobby and closes on the live row, and the five in
/// between are the ordinary create wizard. The rail is drawn so the storyboard
/// reads true; inventing two extra wizard steps to match the drawing would have
/// been the other way round. The five in the middle light as the wizard
/// reports where it is — see [ofWizardStep].
enum LaunchStep {
  brand,
  format,
  prizes,
  sponsorship,
  rules,
  review,
  live;

  /// The rail's step for where the wizard is: its five steps map one to one,
  /// and its created step is the live row.
  static LaunchStep ofWizardStep(TournamentWizardStep step) => switch (step) {
    .format => .format,
    .prizes => .prizes,
    .sponsorship => .sponsorship,
    .rules => .rules,
    .review => .review,
    .done => .live,
  };

  String label(BuildContext context) {
    final t = context.t.sponsor.launch.steps;

    return switch (this) {
      .brand => t.brand,
      .format => t.format,
      .prizes => t.prizes,
      .sponsorship => t.sponsorship,
      .rules => t.rules,
      .review => t.review,
      .live => t.live,
    };
  }
}

class LaunchStepper extends StatelessWidget {
  const LaunchStepper({super.key, required this.current});

  final LaunchStep current;

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.sizeOf(context).width <= Breakpoints.phone;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: .center,
      children: [
        for (final step in LaunchStep.values)
          _Dot(
            index: step.index + 1,
            label: step.label(context),
            isDone: step.index < current.index,
            isCurrent: step == current,
            // A seven-item rail with labels does not fit a phone; the numbers
            // still carry the position, which is what the rail is for.
            showsLabel: !isPhone,
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.index,
    required this.label,
    required this.isDone,
    required this.isCurrent,
    required this.showsLabel,
  });

  final int index;
  final String label;
  final bool isDone;
  final bool isCurrent;
  final bool showsLabel;

  @override
  Widget build(BuildContext context) {
    final tone = isCurrent
        ? Palette.yellow
        : isDone
        ? Palette.green
        : Palette.inkFaint;

    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: .circle,
            color: isCurrent ? Palette.yellow : Colors.transparent,
            border: Border.all(color: tone, width: isCurrent ? 0 : 1.5),
          ),
          child: Center(
            child: Text(
              isDone ? '✓' : '$index',
              style: AppText.badge.copyWith(
                color: isCurrent ? Palette.onPrimary : tone,
              ),
            ),
          ),
        ),
        if (showsLabel) ...[
          const SizedBox(width: 7),
          Text(label, style: AppText.captionFaint.copyWith(color: tone)),
        ],
      ],
    );
  }
}
