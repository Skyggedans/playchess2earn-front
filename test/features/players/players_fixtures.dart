import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_presence.dart';

/// One leaderboard row, with everything the preview reads already on it — no
/// endpoint of its own exists, and none is needed.
Player player({
  int id = 1,
  String nickname = 'winged004',
  String? title = 'FM',
  int? rating = 2140,
  int trend = 12,
  int games = 1284,
  int wins = 700,
  int draws = 184,
  int losses = 400,
  int winPct = 54,
  List<String> streak = const ['W', 'W', 'L', 'D', 'W'],
  PlayerPresence presence = PlayerPresence.online,
  bool isFollowing = false,
  bool canChallenge = true,
  DateTime? joinedAt,
}) => Player(
  id: id,
  nickname: nickname,
  avatarUrl: null,
  country: 'PL',
  rating: rating,
  trend: trend,
  title: title,
  joinedAt: joinedAt ?? DateTime(2023, 4, 2),
  games: games,
  wins: wins,
  draws: draws,
  losses: losses,
  winPct: winPct,
  streak: streak,
  presence: presence,
  isFollowing: isFollowing,
  canChallenge: canChallenge,
);
