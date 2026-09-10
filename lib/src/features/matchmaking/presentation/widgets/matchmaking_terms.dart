import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';

/// The one-line summary of what is being searched for — "Crazyhouse · 3+2".
///
/// Shown on every pre-game card so the player can see, at a glance and at every
/// step, that the terms have not changed under them.
class MatchmakingTerms extends StatelessWidget {
  const MatchmakingTerms({super.key, required this._criteria});

  final MatchmakingCriteria _criteria;

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle.merge(
      style: AppText.bodyDim,
      textAlign: .center,
      child: Row(
        mainAxisSize: .min,
        mainAxisAlignment: .center,
        spacing: 8,
        children: [
          GameVariantText(variant: _criteria.variant),
          if (_criteria.timeLimit == .limited) ...[
            const Text('·'),
            GameTimesShort(
              time: _criteria.time,
              timeIncrement: _criteria.timeIncrement,
            ),
          ],
          const Text('·'),
          // Whether the result moves a rating, which the mockup says out loud
          // and the card never did. Derived rather than sent: a matchmaking
          // game is rated exactly when something is staked on it, which is the
          // same rule the server settles by.
          Text(
            _criteria.bet.isZero
                ? context.t.matchmaking.terms.casual
                : context.t.matchmaking.terms.rated,
          ),
        ],
      ),
    );
  }
}
