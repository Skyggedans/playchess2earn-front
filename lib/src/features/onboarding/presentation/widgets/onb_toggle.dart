import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A labeled gold pill switch for the Fair-play step (mockup `Toggle`): the pill
/// plus a "<label> — On/Off" caption whose state word turns gold when on. Local
/// to onboarding so the feature doesn't reach into the settings widgets.
class OnbToggle extends StatelessWidget {
  const OnbToggle({
    super.key,
    required this.isOn,
    required this.onChanged,
    required this.label,
  });

  final bool isOn;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!isOn),
      borderRadius: const BorderRadius.all(Radius.circular(999)),
      child: Row(
        mainAxisSize: .min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 38,
            height: 22,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isOn ? Palette.yellow : Palette.navy4,
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              border: Border.all(color: isOn ? Palette.yellow : Palette.line),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              alignment: isOn ? .centerRight : .centerLeft,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: isOn ? Palette.onPrimary : Palette.inkDim,
                  shape: .circle,
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$label — '),
                TextSpan(
                  text: isOn ? 'On' : 'Off',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    color: isOn ? Palette.yellow : Palette.inkFaint,
                  ),
                ),
              ],
            ),
            style: AppText.captionMedium.copyWith(fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
