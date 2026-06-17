import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `recmode` — the recording status chip: REC lead, captured channels, state.
///
/// When [on] is false the chip switches to its muted "off" variant — a plain
/// outline, no pulsing dot, and struck-through channel icons.
class RecModeChip extends StatelessWidget {
  const RecModeChip({super.key, this.on = true});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;
    final channelColor = on ? Palette.green : Palette.inkFaint;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: on ? Palette.green.withValues(alpha: 0.07) : Colors.transparent,
        border: Border.all(
          color: on ? Palette.green.withValues(alpha: 0.32) : Palette.line,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        spacing: 8,
        children: [
          if (on)
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: Palette.red,
                shape: .circle,
              ),
            ),
          Text(
            l10n.rec,
            style: AppText.label.copyWith(
              fontSize: 10,
              letterSpacing: 1.2,
              color: on ? Palette.red : Palette.inkFaint,
            ),
          ),
          const Spacer(),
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
          const Spacer(),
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
  }
}
