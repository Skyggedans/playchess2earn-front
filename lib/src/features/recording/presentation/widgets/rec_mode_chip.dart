import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';

/// `recmode` — the recording status chip: REC lead, captured channels, state.
///
/// When [on] is false the chip switches to its muted "off" variant — a plain
/// outline, no pulsing dot, and struck-through channel icons.
class RecModeChip extends StatelessWidget {
  const RecModeChip({super.key, this.on = true, this.expand = false});

  final bool on;

  /// When true the chip fills its parent's width, pushing the on/off state to
  /// the right edge; otherwise it hugs its content. The video panel uses the
  /// full-width form; the compact info bar uses the hugging chip.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;
    final channelColor = on ? Palette.green : Palette.inkFaint;

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: on ? Palette.green.withValues(alpha: 0.07) : Colors.transparent,
        border: Border.all(
          color: on ? Palette.green.withValues(alpha: 0.32) : Palette.line,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: expand ? .max : .min,
        spacing: 8,
        children: [
          // rec-lead — pulsing dot + REC.
          Row(
            mainAxisSize: .min,
            spacing: 5,
            children: [
              if (on) const PulsingDot(color: Palette.red),
              Text(
                l10n.rec,
                style: AppText.label.copyWith(
                  fontSize: 10,
                  letterSpacing: 1.2,
                  color: on ? Palette.red : Palette.inkFaint,
                ),
              ),
            ],
          ),
          // rec-chans — screen / mic / camera.
          Row(
            mainAxisSize: .min,
            spacing: 7,
            children: [
              Icon(
                on
                    ? Icons.desktop_windows_outlined
                    : Icons.desktop_access_disabled_outlined,
                size: 14,
                color: channelColor,
              ),
              Icon(
                on ? Icons.mic_none_outlined : Icons.mic_off_outlined,
                size: 14,
                color: channelColor,
              ),
              Icon(
                on ? Icons.videocam_outlined : Icons.videocam_off_outlined,
                size: 14,
                color: channelColor,
              ),
            ],
          ),
          if (expand) const Spacer(),
          Text(
            on ? l10n.on : l10n.off,
            style: AppText.label.copyWith(
              fontSize: 10.5,
              letterSpacing: 0,
              color: channelColor,
            ),
          ),
        ],
      ),
    );

    // Full-width inside the video card; hugging + left-aligned in the compact
    // info bar.
    return expand ? chip : Align(alignment: Alignment.centerLeft, child: chip);
  }
}
