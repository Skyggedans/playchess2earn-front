import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';

/// The puzzles masthead: the headline and the three numbers that say how the
/// player is doing — rating, day streak, and what they have made this week.
class PuzzleHeroBlock extends StatelessWidget {
  const PuzzleHeroBlock({
    super.key,
    required this._rating,
    required this._dayStreak,
    required this._earned7d,
  });

  final int _rating;
  final int _dayStreak;
  final double _earned7d;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.hero;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.phone);

        return Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              t.eyebrow.toUpperCase(),
              style: AppText.captionStrong.copyWith(
                color: Palette.yellowDeep,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${t.title} '),
                  TextSpan(
                    text: t.titleAccent,
                    style: const TextStyle(color: Palette.yellow),
                  ),
                ],
              ),
              style: AppText.display.copyWith(fontSize: isStacked ? 34 : 52),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Text(
                t.subtitle,
                style: AppText.bodyDim.copyWith(fontSize: 16, height: 1.5),
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: isStacked ? 16 : 20,
              runSpacing: 14,
              crossAxisAlignment: .center,
              children: [
                _HeroStat(
                  label: t.ratingLabel,
                  value: Text(
                    '$_rating',
                    style: AppText.display.copyWith(
                      fontSize: 30,
                      color: Palette.yellow,
                    ),
                  ),
                ),
                const _HeroDivider(),
                _HeroStat(
                  label: t.streakLabel,
                  value: Text(
                    '$_dayStreak🔥',
                    style: AppText.display.copyWith(fontSize: 30),
                  ),
                ),
                const _HeroDivider(),
                _HeroStat(
                  label: t.earnedLabel,
                  value: Row(
                    mainAxisSize: .min,
                    children: [
                      Text(
                        '+',
                        style: AppText.display.copyWith(
                          fontSize: 30,
                          color: Palette.green,
                        ),
                      ),
                      CoinAmount(
                        amount: puzzleAmount(_earned7d),
                        size: 22,
                        color: Palette.green,
                        style: AppText.display.copyWith(
                          fontSize: 30,
                          color: Palette.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        value,
        const SizedBox(height: 2),
        Text(label, style: AppText.caption),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 38, color: Palette.line);
  }
}
