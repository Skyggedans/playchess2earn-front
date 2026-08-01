import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_step_header.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_toggle.dart';

/// Step 3 — fair-play explainer plus the two recording defaults (camera/screen),
/// which are the only persisted values on this step (mockup `StepFairPlay`).
class StepFairPlay extends StatelessWidget {
  const StepFairPlay({
    super.key,
    required this.recordCamera,
    required this.recordScreen,
    required this.onCameraChanged,
    required this.onScreenChanged,
  });

  final bool recordCamera;
  final bool recordScreen;
  final ValueChanged<bool> onCameraChanged;
  final ValueChanged<bool> onScreenChanged;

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
            child: Wrap(
              spacing: 22,
              runSpacing: 10,
              children: [
                OnbToggle(
                  isOn: recordCamera,
                  onChanged: onCameraChanged,
                  label: t.camera,
                ),
                OnbToggle(
                  isOn: recordScreen,
                  onChanged: onScreenChanged,
                  label: t.screen,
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
