import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_step_header.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_toggle.dart';

/// Step 3 — the fair-play explainer (mockup `StepFairPlay`): what Off and Full
/// record, how cheaters get caught, and the money-back guarantee. Nothing here
/// arms a device: a Full game asks for its camera, microphone and screen when
/// the player sits down at it. The one choice kept from this step is whether
/// spectators may see the player in recorded games, off unless switched on.
class StepFairPlay extends StatelessWidget {
  const StepFairPlay({
    super.key,
    required this.isShownToSpectators,
    required this.onSpectatorsChanged,
  });

  final bool isShownToSpectators;
  final ValueChanged<bool> onSpectatorsChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.fairPlay;

    return Column(
      children: [
        OnbStepHeader(title: t.title, subtitle: t.subtitle),
        _FpRow(
          icon: Icons.videocam_outlined,
          title: t.recordingTitle,
          desc: t.recordingDesc,
          extra: Padding(
            padding: const EdgeInsets.only(top: 13),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                OnbToggle(
                  isOn: isShownToSpectators,
                  onChanged: onSpectatorsChanged,
                  label: t.spectators,
                ),
                const SizedBox(height: 6),
                Text(
                  t.spectatorsHint,
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _FpRow(icon: Icons.search, title: t.catchTitle, desc: t.catchDesc),
        const SizedBox(height: 12),
        _FpRow(
          icon: Icons.paid_outlined,
          title: t.guaranteeTitle,
          desc: t.guaranteeDesc,
        ),
      ],
    );
  }
}

class _FpRow extends StatelessWidget {
  const _FpRow({
    required this.icon,
    required this.title,
    required this.desc,
    this.extra,
  });

  final IconData icon;
  final String title;
  final String desc;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Palette.yellowFill08,
              borderRadius: AppRadii.brMd,
              border: Border.all(color: Palette.lineStrong),
            ),
            child: Icon(icon, size: 20, color: Palette.yellow),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(title, style: AppText.bodyStrong.copyWith(fontSize: 15)),
                const SizedBox(height: 5),
                Text(desc, style: AppText.caption.copyWith(height: 1.55)),
                ?extra,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
