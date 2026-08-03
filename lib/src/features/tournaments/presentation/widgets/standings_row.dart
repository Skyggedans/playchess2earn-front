import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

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
    final t = context.t.tournaments.standings;

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: _standing.isMe ? Palette.yellowFill08 : null,
        borderRadius: AppRadii.brSm,
        border: _standing.isInPrizeZone
            ? const Border(left: BorderSide(color: Palette.yellow, width: 3))
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text('${_standing.rank}', style: AppText.captionStrong),
          ),
          _avatar,
          const SizedBox(width: 10),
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
                if (_standing.place == 1) ...[
                  const SizedBox(width: 8),
                  Pill(child: Text(t.champion)),
                ],
              ],
            ),
          ),
          Text('${_standing.rating}', style: AppText.caption),
          // Never on your own row: following yourself is not a thing, and the
          // gap keeps the column aligned.
          if (!_standing.isMe) ...[
            const SizedBox(width: 8),
            FollowHeartButton(
              userId: _standing.userId,
              isInitiallyFollowing: false,
              size: 14,
            ),
          ] else
            const SizedBox(width: 22),
          if (!_isUpcoming) ...[
            const SizedBox(width: 14),
            _ScoreChips(scores: _standing.lastScores),
            const SizedBox(width: 14),
            SizedBox(
              width: 34,
              child: Text(
                '${_standing.points}',
                textAlign: .end,
                style: AppText.bodyBold,
              ),
            ),
          ],
          if (_standing.prize > 0) ...[
            const SizedBox(width: 14),
            CoinAmount(amount: formatMoney(_standing.prize), size: 12),
          ],
        ],
      ),
    );
  }
}

class _ScoreChips extends StatelessWidget {
  const _ScoreChips({required this.scores});

  final List<int> scores;

  /// How many games fit before the row starts to crowd; older ones collapse
  /// into a leading count, because an arena field plays wildly uneven numbers.
  static const int _visible = 8;

  @override
  Widget build(BuildContext context) {
    final hidden = scores.length - _visible;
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
