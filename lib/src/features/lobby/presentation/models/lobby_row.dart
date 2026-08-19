import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// A lobby row flattened from a real [Game] for display.
///
/// [reputation] is the creator's public 0–100 trust score, and is null when the
/// row arrived without one — realtime frames from a backend older than the
/// `rp` field carry no creator reputation. [commission] is the game's standing
/// priority bid, which is what the lobby is ranked by; [position] is the
/// backend's rank over the whole waiting list, not an index into this page.
typedef LobbyRow = ({
  String id,
  String name,
  int rating,
  int? reputation,
  GameVariant mode,
  String tc,
  String stake,
  bool rec,
  int wait,
  bool isOnline,
  bool mine,
  double commission,
  int position,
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
/// [fallbackPosition] stands in when the backend sent no `position` — the row's
/// 1-based place within the current page.
LobbyRow lobbyRowFrom(
  Game game,
  String? myNickname,
  DateTime now, {
  required int fallbackPosition,
}) {
  final nickname = game.creator?.nickname ?? game.creatorNickname ?? '—';
  final created = game.createdAt ?? now;
  final commission = game.commission;

  return (
    id: game.id,
    name: nickname,
    rating: game.creator?.rating ?? 0,
    reputation: game.creator?.reputation,
    mode: game.variant,
    tc: tcOf(game),
    stake: game.bet.format('0'),
    rec: game.recordable,
    wait: now.difference(created).inSeconds.clamp(0, 1 << 30),
    isOnline: game.creatorOnline ?? false,
    mine: myNickname != null && nickname == myNickname,
    commission: commission == null ? 0 : moneyToDouble(commission),
    position: game.position ?? fallbackPosition,
  );
}
