import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The pill switch (mockup `.st-toggle`, 46×26): off = page-dark track with a
/// faint knob, on = green-tinted track with a green knob slid right.
class SettingsToggle extends StatelessWidget {
  const SettingsToggle({
    super.key,
    required this.isOn,
    required this.onChanged,
  });

  final bool isOn;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!isOn),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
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
      ),
    );
  }
}
