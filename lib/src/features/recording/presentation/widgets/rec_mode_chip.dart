import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';

/// `recmode` — the recording status chip. Stretches to its parent's width: the
/// captured channels (screen / mic / camera, in the order `panels.jsx`
/// `RecMode` draws them) sit at the left with On or Off beside them; the red
/// REC lead (pulsing dot + label) sits at the right and is shown only while the
/// game is actually being recorded ([isLive]).
///
/// Always shown, as the mockup has it (`mobile.jsx` 61-71): a game nobody
/// records reads Off, quietly, rather than leaving a player to wonder whether
/// the bar has not loaded.
///
/// The channels shown are the ones a Full game captures on this device: the
/// camera and the microphone always, and the screen where this browser can
/// share one ([isScreenCapable]) — two glyphs on a phone. The tooltip says the
/// same in words.
class RecModeChip extends StatelessWidget {
  const RecModeChip({
    super.key,
    required this.isOn,
    required this.isScreenCapable,
    this.isLive = false,
  });

  /// Below this the chip cannot hold both labels beside the glyphs, and the
  /// steady "ON" gives way — the REC lead is the half that carries news. The
  /// mockup drops glyphs at the same point; either way something has to go.
  static const double _bothLabelsMinWidth = 150;

  /// Narrower still and even the REC word goes; the pulsing dot says it.
  static const double _recLabelMinWidth = 110;

  /// Below this the steady word goes as well, recording or not, and the chip
  /// is its glyphs — whose colour already carries the answer. The compact bar
  /// gained the board's flip (EG-568), and the room for it comes from here
  /// rather than from a control that would overflow the row.
  static const double _steadyLabelMinWidth = 90;

  /// The room the screen glyph takes: the glyph and the gap after it. Each
  /// threshold above grows by it on a device that draws one, so a label gives
  /// way at the same leftover space with three glyphs as with two.
  static const double _screenGlyphWidth = 21;

  /// The gap between two glyphs.
  static const double _glyphGap = 7;

  /// The gap once the chip is down to its glyphs (below
  /// [_steadyLabelMinWidth]): the glyphs close up rather than run into the
  /// REC dot. The compact bar's row is that tight on phones, where it also
  /// carries a player's spectator switch beside Hide (EG-639).
  static const double _tightGlyphGap = 3;

  /// Whether this game is recorded at all.
  final bool isOn;

  /// Whether this device can share a whole screen, and so whether a Full game
  /// captures one here.
  final bool isScreenCapable;

  /// Whether egress is writing it down right now.
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;
    final color = isOn ? Palette.green : Palette.inkFaint;
    final isRecording = isOn && isLive;
    final screenGlyphWidth = isScreenCapable ? _screenGlyphWidth : 0.0;

    final title = switch ((isOn, isScreenCapable)) {
      (false, _) => l10n.offTitle,
      (true, true) => l10n.onTitle,
      (true, false) => l10n.onTitleNoScreen,
    };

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
          final width = constraints.maxWidth;

          final hasSteadyLabel =
              width >=
              (isRecording ? _bothLabelsMinWidth : _steadyLabelMinWidth) +
                  screenGlyphWidth;

          final hasRecLabel = width >= _recLabelMinWidth + screenGlyphWidth;

          final glyphGap = width < _steadyLabelMinWidth + screenGlyphWidth
              ? _tightGlyphGap
              : _glyphGap;

          return Row(
            children: [
              // Captured channels, pinned left.
              if (isScreenCapable) ...[
                Icon(Icons.desktop_windows_outlined, size: 14, color: color),
                SizedBox(width: glyphGap),
              ],
              Icon(Icons.mic_none_outlined, size: 14, color: color),
              SizedBox(width: glyphGap),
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
                if (hasRecLabel) ...[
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

    return Tooltip(message: title, child: chip);
  }
}
