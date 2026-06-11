import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// A lobby row flattened from a real [Game] for display. Fields without a
/// backend yet (`fair`, `online`, `flags`) carry neutral placeholders.
typedef LobbyRow = ({
  String id,
  String name,
  int rating,
  int fair,
  GameVariant mode,
  String tc,
  String stake,
  bool rec,
  int wait,
  bool online,
  bool mine,
  int flags,
});

/// The `base+increment` time control of [game], or `∞` when unlimited.
String tcOf(Game game) {
  if (game.timeLimit == GameTimeLimit.unlimited) {
    return '∞';
  }

  return '${game.time.inMinutes}+${game.timeIncrement.inSeconds}';
}

/// Flattens a [game] into a [LobbyRow] for the lobby list. [myNickname] marks
/// the viewer's own game; [now] anchors the waiting-time calculation.
LobbyRow lobbyRowFrom(Game game, String? myNickname, DateTime now) {
  final nickname = game.creator?.nickname ?? game.creatorNickname ?? '—';
  final created = game.createdAt ?? now;

  return (
    id: game.id,
    name: nickname,
    rating: game.creator?.rating ?? 0,
    // Placeholder until a fair-play score is exposed by the backend.
    fair: 10,
    mode: game.variant,
    tc: tcOf(game),
    stake: game.bet.format('0'),
    rec: game.recordable,
    wait: now.difference(created).inSeconds.clamp(0, 1 << 30),
    // Presence isn't published for waiting games yet.
    online: true,
    mine: myNickname != null && nickname == myNickname,
    flags: 0,
  );
}
