import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// How much of a limit's window is gone (mockup `.rg-use`).
///
/// Turns red near the top rather than at it: a bar that only changes colour
/// once the limit already bites tells the player nothing they cannot already
/// see from being refused.
class RgUsageBar extends StatelessWidget {
  const RgUsageBar({super.key, required this.usage, this.isHot = false});

  /// 0..1.
  final double usage;
  final bool isHot;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(999)),
      child: LinearProgressIndicator(
        value: usage.clamp(0.0, 1.0),
        minHeight: 6,
        backgroundColor: Palette.navy1,
        valueColor: AlwaysStoppedAnimation(
          isHot ? Palette.red : Palette.yellow,
        ),
      ),
    );
  }
}

/// A tinted advisory strip — caution or danger (mockup `.rg-note`,
/// `.rg-banner`, `.rg-stakecap`, `.rp-banner.over`).
class RgNoticeBox extends StatelessWidget {
  const RgNoticeBox({
    super.key,
    required this.icon,
    required this.child,
    this.tone = RgNoticeTone.accent,
  });

  final IconData icon;
  final Widget child;
  final RgNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, border, iconColor) = switch (tone) {
      .accent => (Palette.yellowFill08, Palette.line, Palette.yellow),
      .caution => (
        Palette.cautionFill12,
        Palette.cautionBorder,
        Palette.caution,
      ),
      .danger => (Palette.redFill16, Palette.redBorder, Palette.red),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

enum RgNoticeTone { accent, caution, danger }
