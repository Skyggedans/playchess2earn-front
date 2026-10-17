import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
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

  /// The wizard step this dot stands for, or null for the two the page owns.
  ///
  /// The second dot is the wizard's first step, but the rail goes back from it
  /// to the pre-flight rather than into the wizard — the format is the one
  /// step with nothing before it to return to.
  TournamentWizardStep? get wizardStep => switch (this) {
    .prizes => .prizes,
    .sponsorship => .sponsorship,
    .rules => .rules,
    .review => .review,
    .brand || .format || .live => null,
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
  const LaunchStepper({
    super.key,
    required this.current,
    this.accent,
    this.onStepTap,
    this.hasKeys = true,
  });

  final LaunchStep current;

  /// Told which dot was tapped. Only a passed dot reports: the current one is
  /// where the organizer already is, and a future one has nothing to go back
  /// to. Null leaves the whole rail inert.
  final ValueChanged<LaunchStep>? onStepTap;

  /// Whether the dots carry their E2E keys. A second rail on screen at once —
  /// the page's, behind the wizard that draws its own — gives its keys up so
  /// each key finds one dot.
  final bool hasKeys;

  /// The brand's `#rrggbb`, painted onto the contribution step — the one the
  /// storyboard marks as new — so the rail shows whose launch this is.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.sizeOf(context).width <= Breakpoints.phone;
    final onTap = onStepTap;
    final brandTone = parseAccent(accent);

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
            // The storyboard highlights the sponsorship frame as the new,
            // optional one — the wizard's own rail marks it the same way.
            isNew: step == .sponsorship,
            accent: step == .sponsorship ? brandTone : null,
            // A seven-item rail with labels does not fit a phone; the numbers
            // still carry the position, which is what the rail is for.
            isLabelShown: !isPhone,
            onTap: onTap != null && step.index < current.index
                ? () => onTap(step)
                : null,
            hasKey: hasKeys,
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
    required this.isNew,
    required this.accent,
    required this.isLabelShown,
    required this.onTap,
    required this.hasKey,
  });

  final int index;
  final String label;
  final bool isDone;
  final bool isCurrent;

  /// The storyboard's `◆` — the step the launch flow added.
  final bool isNew;

  /// Paints the dot in the brand's colour instead of the rail's own three.
  final Color? accent;

  final bool isLabelShown;

  /// Null for a dot that is not a way back.
  final VoidCallback? onTap;

  final bool hasKey;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent;

    // The brand's accent wins over the rail's state colours, as it does on
    // the wizard's rung: whose launch this is reads before where it is. A
    // dark accent keeps its ring and gets ink that reads on the page.
    final tone = accent != null
        ? accentInkOn(accent, Palette.navy1)
        : isCurrent
        ? Palette.yellow
        : isDone
        ? Palette.green
        : Palette.inkFaint;

    final fill = accent ?? Palette.yellow;

    final t = context.t.sponsor.launch.rail;

    final state = isCurrent
        ? t.current
        : isDone
        ? t.done
        : t.upcoming;

    final dot = Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: .circle,
            color: isCurrent ? fill : Colors.transparent,
            border: Border.all(
              color: accent ?? tone,
              width: isCurrent ? 0 : 1.5,
            ),
          ),
          child: Center(
            child: Text(
              isDone ? '✓' : '$index',
              style: AppText.badge.copyWith(
                color: isCurrent ? inkOn(fill) : tone,
              ),
            ),
          ),
        ),
        if (isNew) ...[
          const SizedBox(width: 7),
          Text(
            '◆',
            style: AppText.badge.copyWith(
              color: accent == null ? Palette.inkDim : tone,
            ),
          ),
        ],
        if (isLabelShown) ...[
          const SizedBox(width: 7),
          Text(label, style: AppText.captionFaint.copyWith(color: tone)),
        ],
      ],
    );

    // One spoken label for the whole dot, whether or not it can be tapped; only
    // a passed one is announced as a button.
    return Semantics(
      key: hasKey ? E2eKeys.launchRailStep(index) : null,
      button: onTap != null,
      label: t.step(n: index, name: label, state: state),
      onTap: onTap,
      excludeSemantics: true,
      child: onTap == null
          ? dot
          : MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(onTap: onTap, child: dot),
            ),
    );
  }
}
