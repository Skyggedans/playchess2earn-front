import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Adapts a domain [ProfileGame] to the [RecentGame] row view-model the
/// profile UI renders. Fields the backend doesn't track yet (rating delta,
/// tournament, bookmark) default to empty.
RecentGame recentGameFromProfile(ProfileGame game) {
  return (
    id: game.id,
    mode: _modeLabel(game),
    timeControl: '${game.timeBase}+${game.timeIncrement}',
    kind: game.stake > 0 ? GameKind.rated : GameKind.casual,
    isWhite: game.isWhite,
    opponent: game.opponentNickname ?? 'Unknown',
    opponentRating: game.opponentRating ?? 1500,
    result: switch (game.result) {
      ProfileGameResult.win => GameResult.win,
      ProfileGameResult.loss => GameResult.loss,
      ProfileGameResult.draw => GameResult.draw,
    },
    money: game.money,
    ratingDelta: game.ratingDelta,
    date: _formatDate(game.playedAt),
    tournament: null,
    isBookmarked: false,
  );
}

/// The display "mode": the speed bucket for standard chess, otherwise the
/// variant's pretty name. Mirrors the mockup's mode tabs and matches the keys
/// used by `gameModeIcon`.
String _modeLabel(ProfileGame game) => switch (game.variant) {
  'CLASSIC' => _speedLabel(game.timeBase, game.timeIncrement),
  'CRAZY_HOUSE' => 'Crazyhouse',
  'CHESS_960' || 'CHESS960' => 'Chess960',
  'KING_OF_HILL' => 'King of the Hill',
  'THREE_CHECK' => 'Three-check',
  'ANTICHESS' => 'Antichess',
  'ATOMIC' => 'Atomic',
  'HORDE' => 'Horde',
  'RACING_KINGS' => 'Racing Kings',
  _ => 'Classic',
};

/// Buckets a `base + increment` control (minutes, seconds) by estimated length,
/// mirroring `GameSpeedClass.fromTimeControl`.
String _speedLabel(int base, int inc) {
  final est = base * 60 + 40 * inc;

  if (est < 180) return 'Bullet';

  if (est < 480) return 'Blitz';

  if (est < 1500) return 'Rapid';

  return 'Classic';
}

String _formatDate(DateTime d) {
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');

  return '${_months[d.month - 1]} ${d.day}, $hh:$mm';
}
