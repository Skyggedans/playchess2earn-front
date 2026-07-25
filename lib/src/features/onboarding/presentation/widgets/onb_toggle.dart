import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A labeled pill switch for the Fair-play step (mockup `Toggle`): the pill plus
/// a "<label> — On/Off" caption. Local to onboarding so the feature doesn't reach
/// into the settings feature's widgets.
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          mainAxisSize: .min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 46,
              height: 26,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isOn ? Palette.greenFill16 : Palette.navy1,
                borderRadius: const BorderRadius.all(Radius.circular(999)),
                border: Border.all(color: isOn ? Palette.green : Palette.line),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 160),
                alignment: isOn ? .centerRight : .centerLeft,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isOn ? Palette.green : Palette.inkFaint,
                    shape: .circle,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$label — ${isOn ? 'On' : 'Off'}',
              style: AppText.captionMedium,
            ),
          ],
        ),
      ),
    );
  }
}
