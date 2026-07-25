import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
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
      crossAxisAlignment: .start,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.bodyDim),
        const SizedBox(height: 24),
        _FpRow(
          icon: Icons.videocam_outlined,
          title: t.recordingTitle,
          desc: t.recordingDesc,
          extra: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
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
        _FpRow(icon: Icons.search, title: t.catchTitle, desc: t.catchDesc),
        _FpRow(
          icon: Icons.verified_outlined,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Palette.navy2,
              borderRadius: AppRadii.brSm,
              border: Border.all(color: Palette.line),
            ),
            child: Icon(icon, size: 20, color: Palette.yellow),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(title, style: AppText.bodyStrong),
                const SizedBox(height: 4),
                Text(desc, style: AppText.caption),
                ?extra,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
