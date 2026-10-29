import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';

/// The strongest step (mockup `RgExclusionCard`).
///
/// A danger card, and the buttons are soft red rather than gold: nothing on
/// this card is an action to be nudged towards.
class RgExclusionCard extends StatelessWidget {
  const RgExclusionCard({super.key, required this.state, required this.onPick});

  final ResponsibleState state;

  /// Null months means permanent.
  final void Function(int? months) onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.t.responsible.exclusion;

    return SettingsCard(
      title: t.title,
      isDanger: true,
      trailing: Text(
        t.hint,
        style: AppText.caption.copyWith(color: Palette.inkFaint),
      ),
      children: [
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: t.body),
              const TextSpan(text: ' '),
              TextSpan(text: t.bodyStrong, style: AppText.captionStrong),
            ],
          ),
          style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
        ),
        const SizedBox(height: 10),
        Text(
          t.body2,
          style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...state.selfExclusionMonths.map(
              (months) => RgSoftRedButton(
                key: E2eKeys.rgExcludeOpen(months),
                label: exclusionLabel(context, months),
                onPressed: () => onPick(months),
              ),
            ),
            RgSoftRedButton(
              key: E2eKeys.rgExcludePermanent,
              // The ellipsis is the mockup's: a permanent exclusion opens a
              // dialog you can still walk back out of.
              label: '${t.permanently}…',
              onPressed: () => onPick(null),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

/// `6 months` / `1 year` — a year said as twelve months reads as longer than it
/// is meant to.
String exclusionLabel(BuildContext context, int months) {
  final t = context.t.responsible.exclusion;

  if (months == 12) return t.year;

  return t.months(count: months);
}

/// A red-tinted secondary action (mockup `.btn-soft-red`).
class RgSoftRedButton extends StatelessWidget {
  const RgSoftRedButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Palette.redFill16,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.redBorder),
        ),
        child: Text(
          label,
          style: AppText.captionStrong.copyWith(color: Palette.redSoft),
        ),
      ),
    );
  }
}
