import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The fixed "✓ Saved" confirmation pill (mockup `.st-saved`), faded in for a
/// moment after every autosave.
class SavedToast extends StatelessWidget {
  const SavedToast({super.key, required this.isVisible});

  final bool isVisible;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isVisible ? 1 : 0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
            border: Border.all(color: Palette.green),
            boxShadow: surfaceShadow,
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.check_rounded, size: 16, color: Palette.green),
              const SizedBox(width: 8),
              Text(context.t.settings.savedToast, style: AppText.bodyStrong),
            ],
          ),
        ),
      ),
    );
  }
}
