import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The small gold tier pill (GM/IM/FM/CM) shown next to a player's name.
///
/// One badge for the whole app: the players board derives it from rating, and
/// the tournaments board copies it from a proven lichess or chess.com link. Two
/// sources, but the same claim — so it must not be two different pills.
class TitleBadge extends StatelessWidget {
  const TitleBadge(this._title, {super.key});

  final String _title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: const BoxDecoration(
        color: Palette.yellow,
        borderRadius: BorderRadius.all(Radius.circular(5)),
      ),
      child: Text(_title, style: AppText.label.copyWith(color: Palette.navy1)),
    );
  }
}
