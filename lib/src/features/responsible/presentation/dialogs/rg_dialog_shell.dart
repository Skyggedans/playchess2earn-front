import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The shell every responsible-play confirmation shares (mockup `.rg-modal`).
///
/// The same `Dialog(navy2, brXl, 440)` the settings dialogs use — a decision
/// this size should not arrive in unfamiliar chrome.
class RgDialogShell extends StatelessWidget {
  const RgDialogShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.isDanger = false,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Palette.navy2,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brXl,
        side: BorderSide(color: isDanger ? Palette.redBorder : Palette.line),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Text(
                  title,
                  style: AppText.h2.copyWith(
                    color: isDanger ? Palette.red : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: AppText.caption.copyWith(
                    color: Palette.inkDim,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One consequence, spelled out (mockup `.rg-list li`).
class RgBullet extends StatelessWidget {
  const RgBullet({super.key, required this.child, this.isDanger = false});

  final Widget child;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: isDanger ? Palette.red : Palette.yellow,
                shape: .circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// The "I understand" gate every one of these dialogs puts in front of its
/// confirm button.
class RgAcknowledgeCheck extends StatelessWidget {
  const RgAcknowledgeCheck({
    super.key,
    required this.label,
    required this.isChecked,
    required this.onChanged,
  });

  final String label;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!isChecked),
      behavior: .opaque,
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Checkbox(
            value: isChecked,
            onChanged: (value) => onChanged(value ?? false),
            visualDensity: .compact,
            materialTapTargetSize: .shrinkWrap,
            side: const BorderSide(color: Palette.lineStrong),
            activeColor: Palette.yellow,
            checkColor: Palette.onPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: AppText.caption.copyWith(
                  color: Palette.ink,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
