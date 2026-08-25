import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';

/// `recmode` — the recording status chip. Stretches to its parent's width: the
/// captured channels (mic / camera) sit at the left, always active and green;
/// the red REC lead (pulsing dot + label) sits at the right and is shown only
/// while the game is actually being recorded ([recording]).
///
/// The channels shown are the ones the client actually publishes — see
/// `RecordingRoom._publishMedia`. Screen capture is not among them, so no
/// screen icon is drawn here.
class RecModeChip extends StatelessWidget {
  const RecModeChip({super.key, this.recording = true});

  /// Below this the chip cannot hold both labels beside the glyphs, and the
  /// steady "ON" gives way — the REC lead is the half that carries news. The
  /// mockup drops glyphs at the same point; either way something has to go.
  static const double _bothLabelsMinWidth = 150;

  /// Narrower still and even the REC word goes; the pulsing dot says it.
  static const double _recLabelMinWidth = 110;

  final bool recording;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Palette.green.withValues(alpha: 0.07),
        border: Border.all(color: Palette.green.withValues(alpha: 0.32)),
        borderRadius: BorderRadius.circular(9),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasSteadyLabel =
              !recording || constraints.maxWidth >= _bothLabelsMinWidth;

          return Row(
            children: [
              // Captured channels — always active/green, pinned left.
              const Icon(
                Icons.mic_none_outlined,
                size: 14,
                color: Palette.green,
              ),
              const SizedBox(width: 7),
              const Icon(
                Icons.videocam_outlined,
                size: 14,
                color: Palette.green,
              ),
              if (hasSteadyLabel) ...[
                const SizedBox(width: 8),
                Text(
                  l10n.on,
                  style: AppText.label.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 0,
                    color: Palette.green,
                  ),
                ),
              ],
              const Spacer(),
              // REC lead — red pulsing dot + label, only while recording,
              // pinned right.
              if (recording) ...[
                const PulsingDot(color: Palette.red),
                if (constraints.maxWidth >= _recLabelMinWidth) ...[
                  const SizedBox(width: 5),
                  Text(
                    l10n.rec,
                    style: AppText.label.copyWith(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      color: Palette.red,
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}
