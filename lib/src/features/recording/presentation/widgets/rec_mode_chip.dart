import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';

/// `recmode` — the recording status chip. Stretches to its parent's width: the
/// captured channels (mic / camera) sit at the left with On or Off beside them;
/// the red REC lead (pulsing dot + label) sits at the right and is shown only
/// while the game is actually being recorded ([isLive]).
///
/// Always shown, as the mockup has it (`mobile.jsx` 61-71): a game nobody
/// records reads Off, quietly, rather than leaving a player to wonder whether
/// the bar has not loaded.
///
/// The channels shown are the ones the client actually publishes — see
/// `RecordingRoom._publishMedia`. Screen capture is not among them, so no
/// screen icon is drawn here.
class RecModeChip extends StatelessWidget {
  const RecModeChip({super.key, required this.isOn, this.isLive = false});

  /// Below this the chip cannot hold both labels beside the glyphs, and the
  /// steady "ON" gives way — the REC lead is the half that carries news. The
  /// mockup drops glyphs at the same point; either way something has to go.
  static const double _bothLabelsMinWidth = 150;

  /// Narrower still and even the REC word goes; the pulsing dot says it.
  static const double _recLabelMinWidth = 110;

  /// Below this the steady word goes as well, recording or not, and the chip
  /// is its two glyphs — whose colour already carries the answer. The compact
  /// bar gained the board's flip (EG-568), and the room for it comes from
  /// here rather than from a control that would overflow the row.
  static const double _steadyLabelMinWidth = 90;

  /// Whether this game is recorded at all.
  final bool isOn;

  /// Whether egress is writing it down right now.
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;
    final color = isOn ? Palette.green : Palette.inkFaint;
    final isRecording = isOn && isLive;

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isOn ? Palette.green.withValues(alpha: 0.07) : null,
        border: Border.all(
          color: isOn ? Palette.green.withValues(alpha: 0.32) : Palette.line,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasSteadyLabel =
              constraints.maxWidth >=
              (isRecording ? _bothLabelsMinWidth : _steadyLabelMinWidth);

          return Row(
            children: [
              // Captured channels, pinned left.
              Icon(Icons.mic_none_outlined, size: 14, color: color),
              const SizedBox(width: 7),
              Icon(Icons.videocam_outlined, size: 14, color: color),
              if (hasSteadyLabel) ...[
                const SizedBox(width: 8),
                Text(
                  isOn ? l10n.on : l10n.off,
                  style: AppText.label.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 0,
                    color: color,
                  ),
                ),
              ],
              const Spacer(),
              // REC lead — red pulsing dot + label, only while recording,
              // pinned right.
              if (isRecording) ...[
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

    if (isOn) return chip;

    return Tooltip(message: l10n.offTitle, child: chip);
  }
}
