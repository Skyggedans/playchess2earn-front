import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';

/// One arena in the mode grid.
///
/// A mode the server has not enabled renders in the same shape, dimmed, with a
/// "Soon" pill where the call to action sits and no tap target. Availability is
/// never decided here — a staked mode needs both the product switch and money
/// enforcement, and only the server knows.
class PuzzleModeCard extends StatelessWidget {
  const PuzzleModeCard({super.key, required this._mode, required this._onPlay});

  final PuzzleModeInfo _mode;
  final ValueChanged<PuzzleMode> _onPlay;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.modes;
    final copy = _mode.key.copy(context);
    final accent = _mode.key.accent;
    final isEnabled = _mode.isAvailable;

    // `.mode-card.hot` — the border warms towards the arena's own accent.
    final borderColor = _mode.isPopular
        ? Color.lerp(Palette.line, accent, .38)!
        : Palette.line;

    final card = Opacity(
      opacity: isEnabled ? 1 : 0.55,
      child: Container(
        padding: HubFrame.cardPadding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: .topLeft,
            end: .bottomRight,
            colors: [Palette.navy2, Palette.navy1],
          ),
          borderRadius: AppRadii.brXl,
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              crossAxisAlignment: .start,
              children: [
                // `.mode-topL` — the glyph and the badge share one line, 9
                // apart. The card has the mockup's room only at the mockup's
                // scale; where a narrower window leaves none, the badge drops
                // under the glyph rather than overflowing into the stakes.
                Expanded(
                  child: Wrap(
                    spacing: 9,
                    runSpacing: 6,
                    crossAxisAlignment: .center,
                    children: [
                      GlyphBadge(
                        icon: _mode.key.icon,
                        background: accent.withValues(alpha: .16),
                        foreground: accent,
                      ),
                      if (_mode.isPopular)
                        Pill(
                          background: Palette.redFill16,
                          foreground: Palette.red,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Text(
                            '🔥 ${t.popular.toUpperCase()}',
                            softWrap: false,
                            overflow: .clip,
                            style: AppText.label.copyWith(
                              fontSize: 10.5,
                              letterSpacing: .5,
                              color: Palette.red,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_mode.stakes.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: .end,
                    mainAxisSize: .min,
                    children: [
                      Text(
                        t.stakes.toUpperCase(),
                        style: AppText.label.copyWith(letterSpacing: .6),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: .min,
                        children: [
                          CoinAmount(
                            amount: puzzleAmount(_mode.stakes.first),
                            size: 12,
                          ),
                          Text('–', style: AppText.caption),
                          CoinAmount(
                            amount: puzzleAmount(_mode.stakes.last),
                            size: 12,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(copy.name, style: HubFrame.modeName(context)),
            const SizedBox(height: 8),
            Text(copy.tagline, style: AppText.caption.copyWith(color: accent)),
            const SizedBox(height: 12),
            // `.mode-blurb { flex: 1 }` — the blurb takes the slack so the call
            // to action sits on the same line across the whole row.
            Expanded(
              child: Text(
                copy.blurb,
                style: AppText.bodyDim.copyWith(height: 1.5),
              ),
            ),
            const SizedBox(height: 16),
            // The mockup's `.mode-cta` has a 44 px minimum on the phone frame.
            // It is not reproduced here on purpose: the whole card is the tap
            // target (the GestureDetector below wraps it), so the row is a
            // label, not a button, and padding it would only push the card
            // taller than its neighbours.
            if (isEnabled)
              Row(
                mainAxisSize: .min,
                children: [
                  Text(
                    t.play,
                    style: AppText.actionStrong.copyWith(color: accent),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward, size: 16, color: accent),
                ],
              )
            else
              Pill(
                background: Palette.navy3,
                foreground: Palette.inkDim,
                child: Text(t.soon.toUpperCase()),
              ),
          ],
        ),
      ),
    );

    if (!isEnabled) return card;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: () => _onPlay(_mode.key), child: card),
    );
  }
}
