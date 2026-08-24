import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The fixed "✓ Saved" confirmation pill (mockup `.st-saved`), faded in for a
/// moment after every autosave — and its red twin after one that failed. One
/// widget rather than two so the two outcomes can never overlap on screen.
class SavedToast extends StatelessWidget {
  const SavedToast({super.key, required this.isVisible, this.isError = false});

  final bool isVisible;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings;
    final accent = isError ? Palette.red : Palette.green;

    return IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isVisible ? 1 : 0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
            border: Border.all(color: accent),
            boxShadow: surfaceShadow,
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(
                isError ? Icons.error_outline_rounded : Icons.check_rounded,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 8),
              Text(
                isError ? t.saveFailedToast : t.savedToast,
                style: AppText.bodyStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
