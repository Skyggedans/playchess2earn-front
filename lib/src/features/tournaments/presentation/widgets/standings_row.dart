import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/rank_medal.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// Below this the name loses to its own decorations. Measured at a 390px
/// phone, where the row is handed about 358 and the rank, avatar, title, pill,
/// heart and points leave the nickname nothing at all.
const double _badgeFloor = 420;

/// One player in the standings.
///
/// The per-game score chips are server truth replayed, not client arithmetic:
/// the arena's double-point streak means the same result is worth 2 or 4
/// depending on history, and only the server knows which applied.
class StandingsRow extends StatelessWidget {
  const StandingsRow({
    super.key,
    required this._standing,
    required this._avatar,
    this._isUpcoming = false,
  });

  final TournamentStanding _standing;
  final Widget _avatar;
  final bool _isUpcoming;

  @override
  Widget build(BuildContext context) {
    // Measured here, not at the chips: a bare AdaptiveArea inside a Row is
    // handed unbounded width and would always read as wide.
    return LayoutBuilder(
      builder: (context, constraints) => _row(
        context,
        isNarrow: constraints.maxWidth <= Breakpoints.phone,
        // A second, much tighter threshold, and deliberately not the same one.
        // The page's gutter is sized from the window, so beside the chat rail
        // a 1440px desktop hands this row about 716px — under the phone
        // breakpoint, though there is room here for everything. What actually
        // runs out is the name column, and only around a real phone's width.
        hasRoomForBadges: constraints.maxWidth > _badgeFloor,
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required bool isNarrow,
    required bool hasRoomForBadges,
  }) {
    final t = context.t.tournaments.standings;

    // The mockup tightens the whole row on a phone rather than only dropping
    // the scores — with desktop gaps the name column was squeezed to four
    // pixels and the row overflowed anyway.
    final gap = isNarrow ? 8.0 : 14.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: EdgeInsets.symmetric(horizontal: isNarrow ? 8 : 12, vertical: 9),
      decoration: BoxDecoration(
        color: _standing.isMe ? Palette.yellowFill08 : null,
        borderRadius: AppRadii.brSm,
        border: _standing.isInPrizeZone
            ? const Border(left: BorderSide(color: Palette.yellow, width: 3))
            : null,
      ),
      child: Row(
        children: [
          // Once places are settled the podium gets its metals; while play is
          // running a rank is just a number and a medal would be a promise.
          if (_standing.place != null)
            RankMedal(rank: _standing.place!, width: isNarrow ? 24 : 34)
          else
            SizedBox(
              width: isNarrow ? 24 : 34,
              child: Text('${_standing.rank}', style: AppText.captionStrong),
            ),
          _avatar,
          SizedBox(width: isNarrow ? 8 : 10),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    _standing.nickname,
                    style: AppText.bodyBold,
                    overflow: .ellipsis,
                  ),
                ),
                // Dropped only where the name would otherwise lose: a row
                // that shows a title but not who holds it is worse than one
                // that shows neither.
                if (hasRoomForBadges && _standing.title != null) ...[
                  const SizedBox(width: 6),
                  TitleBadge(_standing.title!),
                ],
                if (_standing.isOnFire) ...[
                  const SizedBox(width: 6),
                  Tooltip(
                    message: t.streak,
                    child: const Icon(
                      Icons.local_fire_department_rounded,
                      size: 15,
                      color: Palette.yellow,
                    ),
                  ),
                ],
                // Same reason: at 390px this pill took the whole name
                // column, so the one row whose name matters most was the one
                // that did not show it. The gold medal beside it already says
                // who won.
                if (hasRoomForBadges && _standing.place == 1) ...[
                  const SizedBox(width: 8),
                  Pill(child: Text(t.champion)),
                ],
                // The reputation already arrives on every row and the pill is
                // the same one the lobby and the live cards draw. Desktop only:
                // on a phone the name column has nothing to spare.
                if (!isNarrow) ...[
                  const SizedBox(width: 8),
                  ReputationPill(
                    reputation: _standing.reputation,
                    isDense: true,
                  ),
                ],
              ],
            ),
          ),
          // The rating is the first thing to go: it is on the player's own
          // profile, and the name it belongs to is not.
          if (!isNarrow) Text('${_standing.rating}', style: AppText.caption),
          // Never on your own row: following yourself is not a thing, and the
          // gap keeps the column aligned.
          if (!_standing.isMe) ...[
            const SizedBox(width: 8),
            FollowHeartButton(
              userId: _standing.userId,
              isInitiallyFollowing: _standing.isFollowing,
              size: 14,
            ),
          ] else
            const SizedBox(width: 22),
          if (!_isUpcoming) ...[
            SizedBox(width: gap),
            // Up to eight chips do not fit a phone — the row overflowed
            // inside its card at 390. The mockup drops the sequence there too
            // and keeps rank, name, points and prize.
            if (!isNarrow) ...[
              ScoreChips(scores: _standing.lastScores),
              const SizedBox(width: 14),
            ],
            SizedBox(
              width: isNarrow ? 26 : 34,
              child: Text(
                '${_standing.points}',
                textAlign: .end,
                style: AppText.bodyBold,
              ),
            ),
          ],
          if (_standing.prize > 0) ...[
            SizedBox(width: gap),
            CoinAmount(amount: formatMoney(_standing.prize), size: 12),
          ],
        ],
      ),
    );
  }
}

/// The per-game scores, newest last.
///
/// Server truth replayed, never client arithmetic: the arena's doubled streak
/// means the same result pays 2 or 4 depending on history, and only the server
/// knows which applied. Public because the position card shows the viewer's own
/// run in the same shape.
class ScoreChips extends StatelessWidget {
  const ScoreChips({super.key, required this.scores, this.visible = 8});

  final List<int> scores;

  /// How many games fit before the row starts to crowd; older ones collapse
  /// into a leading count, because an arena field plays wildly uneven numbers.
  final int visible;

  @override
  Widget build(BuildContext context) {
    final hidden = scores.length - visible;
    final shown = hidden > 0 ? scores.sublist(hidden) : scores;

    return Row(
      mainAxisSize: .min,
      children: [
        if (hidden > 0) ...[
          Text('+$hidden', style: AppText.captionFaint),
          const SizedBox(width: 6),
        ],
        ...shown.map(
          (points) => Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(right: 3),
            alignment: .center,
            decoration: BoxDecoration(
              color: scoreTone(points).withValues(alpha: 0.16),
              borderRadius: const BorderRadius.all(Radius.circular(5)),
            ),
            child: Text(
              '$points',
              style: AppText.badge.copyWith(color: scoreTone(points)),
            ),
          ),
        ),
      ],
    );
  }
}
