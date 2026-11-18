import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The free daily puzzle: the streak it protects, and the button that starts it.
///
/// Stays playable once today's is taken — the streak is already safe, so the
/// call to action just stops promising something it no longer gives.
class FreePuzzleCard extends StatelessWidget {
  const FreePuzzleCard({
    super.key,
    required this._dayStreak,
    required this._isAvailable,
    required this._isBusy,
    required this._onSolve,
  });

  final int _dayStreak;
  final bool _isAvailable;
  final bool _isBusy;
  final VoidCallback _onSolve;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.free;
    final hasStreak = _dayStreak > 0;

    // `.raised` under a `160deg` gradient — the card is lifted off the page
    // rather than being another flat panel, which is what makes it read as the
    // one thing on the masthead you can act on.
    return Container(
      padding: HubFrame.cardPadding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: .topLeft,
          end: .bottomRight,
          colors: [Palette.navy3, Palette.navy2],
        ),
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Align(
            alignment: .centerLeft,
            child: Pill(child: Text(t.tag.toUpperCase())),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // `.free-glyph` — the knight, drawn as the vector piece so it
              // stays gold where the ♞ glyph would land in an emoji font.
              const GlyphBadge(
                glyph: Center(child: PieceMark(role: .knight, size: 30)),
                boxSize: 44,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(
                      t.title,
                      style: AppText.bodyBold.copyWith(
                        fontSize: 16,
                        fontWeight: .w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(t.subtitle, style: AppText.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              // The streak is a fire chip, not a gold one — `rgba(253,103,70,.12)`.
              color: Palette.redFill12,
              borderRadius: AppRadii.brSm,
            ),
            child: Row(
              children: [
                const Text('🔥', style: TextStyle(fontSize: 15)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    hasStreak ? t.streak(count: _dayStreak) : t.noStreak,
                    style: AppText.captionStrong,
                    overflow: .ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    hasStreak ? '· ${t.streakHint}' : '· ${t.noStreakHint}',
                    style: AppText.caption,
                    overflow: .ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!_isAvailable)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                t.taken,
                style: AppText.caption.copyWith(color: Palette.green),
              ),
            ),
          GhostButton(
            expand: true,
            onPressed: _isBusy ? null : _onSolve,
            child: Text(_isAvailable ? t.cta : t.playAnyway),
          ),
        ],
      ),
    );
  }
}
