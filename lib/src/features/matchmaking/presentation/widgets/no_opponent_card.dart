import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/matchmaking_limits.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_terms.dart';

/// "No opponent found" — a search that ran out its [matchmakingSearchLimit]
/// and was called off on the server (EG-764).
///
/// The mockup draws no such state; this one keeps the searching card's frame
/// and type, and offers the two ways on: the same search once more, or the
/// lobby, where a game can be picked by hand.
///
/// A free search in a variant the computer plays also offers a game against
/// it (EG-883), as the primary action above the other two — a human is
/// offered the computer only once matchmaking has found nobody.
class NoOpponentCard extends StatelessWidget {
  const NoOpponentCard({
    super.key,
    required this._criteria,
    required this._isBusy,
    required this._onSearchAgain,
    required this._onBrowseLobby,
    this._onPlayComputer,
  });

  /// The terms the search ran on; null when the page never saw them.
  final MatchmakingCriteria? _criteria;
  final bool _isBusy;
  final VoidCallback _onSearchAgain;
  final VoidCallback _onBrowseLobby;

  /// Null when the search may not be offered the computer — a staked one, or
  /// a variant it does not play.
  final VoidCallback? _onPlayComputer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.matchmaking.noOpponent;
    final criteria = _criteria;
    final onPlayComputer = _onPlayComputer;
    final hasComputer = onPlayComputer != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 34),
        child: Column(
          mainAxisSize: .min,
          spacing: 14,
          children: [
            const Icon(Icons.person_search, size: 44, color: Palette.yellow),
            Text(
              l10n.title,
              style: AppText.h3.copyWith(fontSize: 26),
              textAlign: .center,
            ),
            if (criteria != null) MatchmakingTerms(criteria: criteria),
            Text(
              l10n.body(seconds: matchmakingSearchLimit.inSeconds),
              style: AppText.bodyDim,
              textAlign: .center,
            ),
            if (hasComputer)
              GoldButton(
                key: E2eKeys.matchmakingPlayComputer,
                expand: true,
                onPressed: _isBusy ? null : onPlayComputer,
                child: Row(
                  mainAxisSize: .min,
                  spacing: 8,
                  children: [
                    const Icon(Icons.smart_toy_rounded, size: 18),
                    Flexible(
                      child: Text(
                        l10n.playComputer,
                        overflow: .ellipsis,
                        textAlign: .center,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: GhostButton(
                    expand: true,
                    onPressed: _onBrowseLobby,
                    child: Text(
                      l10n.browseLobby,
                      overflow: .ellipsis,
                      textAlign: .center,
                    ),
                  ),
                ),
                Expanded(
                  child: hasComputer
                      ? GhostButton(
                          expand: true,
                          onPressed: _isBusy ? null : _onSearchAgain,
                          child: Text(
                            l10n.searchAgain,
                            overflow: .ellipsis,
                            textAlign: .center,
                          ),
                        )
                      : GoldButton(
                          expand: true,
                          isBusy: _isBusy,
                          onPressed: _isBusy ? null : _onSearchAgain,
                          child: Text(
                            l10n.searchAgain,
                            overflow: .ellipsis,
                            textAlign: .center,
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
