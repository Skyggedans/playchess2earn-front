import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The centered title + subtitle that opens every onboarding step (mockup
/// `.onb-h` / `.onb-sub`): a 33px display heading over a dimmed, width-capped
/// subtitle.
class OnbStepHeader extends StatelessWidget {
  const OnbStepHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .center,
      children: [
        Text(
          title,
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 33),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Text(
            subtitle,
            textAlign: .center,
            style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
          ),
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}
