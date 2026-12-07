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
///
/// [title] is the badge beside the name — GM/IM/FM/CM, null below that.
/// [lastSeen] is when an offline creator was last at the board, and is null
/// both while they are online and when the server had nothing to say; the row
/// then falls back to the plain "offline" it always showed.
typedef LobbyRow = ({
  String id,
  String name,
  String? title,
  String? backerBadgeLabel,
  String? backerBadgeIcon,
  int rating,
  int? reputation,
  GameVariant mode,
  String tc,
  String stake,
  bool rec,
  int wait,
  bool isOnline,
  DateTime? lastSeen,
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
///
/// [rankedPosition] goes the other way and *overrides* the server's, for the
/// one read where the client knows better: page zero of an unfiltered lobby is
/// places one, two, three by construction, whereas the server's per-row rank
/// comes from a `ROW_NUMBER()` over `commission DESC` with no tiebreaker — so
/// in a lobby where nobody has bid the two need not agree.
LobbyRow lobbyRowFrom(
  Game game,
  String? myNickname,
  DateTime now, {
  required int fallbackPosition,
  int? rankedPosition,
}) {
  final nickname = game.creator?.nickname ?? game.creatorNickname ?? '—';
  final created = game.createdAt ?? now;
  final commission = game.commission;

  final creator = game.creator;
  final isOnline = game.creatorOnline ?? false;

  return (
    id: game.id,
    name: nickname,
    title: creator?.title,
    backerBadgeLabel: creator?.backerBadgeLabel,
    backerBadgeIcon: creator?.backerBadgeIcon,
    rating: creator?.rating ?? 0,
    reputation: creator?.reputation,
    mode: game.variant,
    tc: tcOf(game),
    stake: game.bet.format('0'),
    rec: game.recordable,
    wait: now.difference(created).inSeconds.clamp(0, 1 << 30),
    isOnline: isOnline,
    // Only meaningful while they are away; the server withholds it otherwise.
    lastSeen: isOnline ? null : creator?.presence?.lastSeenAt,
    mine: myNickname != null && nickname == myNickname,
    commission: commission == null ? 0 : moneyToDouble(commission),
    position: rankedPosition ?? game.position ?? fallbackPosition,
  );
}

extension LobbyRowPromotion on LobbyRow {
  /// Whether this row's place was paid for: any standing boost at all.
  bool get isPromoted => commission > 0;
}
