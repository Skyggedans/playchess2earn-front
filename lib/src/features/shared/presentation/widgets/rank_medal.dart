import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The place a player finished in, as a medal for the top three and a plain
/// number for everyone else.
///
/// The tournaments lobby's Top 10, a finished tournament's table and the puzzle
/// hub's top earners all draw the same thing, which is why it is one widget in
/// shared/: the podium is the same podium whichever board it stands on. The
/// puzzles mockup colours the digit and draws no ring; the ring is kept so a
/// rank reads the same across the app rather than matching each page's CSS.
class RankMedal extends StatelessWidget {
  const RankMedal({super.key, required this._rank, this._width = 26});

  final int _rank;
  final double _width;

  /// Null for anything outside the podium — there is no fourth metal.
  static Color? metalFor(int rank) => switch (rank) {
    1 => Palette.medalGold,
    2 => Palette.medalSilver,
    3 => Palette.medalBronze,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final metal = metalFor(_rank);

    if (metal == null) {
      // `.rank { text-align: center }` — the digits sit under the medals, and
      // a list that centres its own "you" row must centre these too or the two
      // columns of numbers drift apart.
      return SizedBox(
        width: _width,
        child: Text(
          '$_rank',
          textAlign: .center,
          style: AppText.captionStrong.copyWith(color: Palette.inkFaint),
        ),
      );
    }

    return SizedBox(
      width: _width,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: .circle,
            color: metal.withValues(alpha: .18),
            border: Border.all(color: metal, width: 1.5),
          ),
          child: Text(
            '$_rank',
            style: AppText.captionStrong.copyWith(fontSize: 11, color: metal),
          ),
        ),
      ),
    );
  }
}
