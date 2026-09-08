import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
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
  double earned = 184500,
  double? avgStake = 100,
  List<String> streak = const ['W', 'W', 'L', 'D', 'W'],
  PlayerPresence presence = PlayerPresence.online,
  String? currentGameId,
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
  earned: earned,
  avgStake: avgStake,
  streak: streak,
  presence: presence,
  currentGameId: currentGameId,
  isFollowing: isFollowing,
  canChallenge: canChallenge,
);

/// One row of the weekly money rail.
PlayerEarnerRow earner({
  int rank = 1,
  int userId = 1,
  String nickname = 'Inventing_Invention',
  String? title = 'GM',
  String? country = 'NO',
  int games = 14,
  int wins = 10,
  double earned = 5486,
  double delta = 987,
}) => PlayerEarnerRow(
  rank: rank,
  userId: userId,
  nickname: nickname,
  avatarUrl: null,
  country: country,
  title: title,
  games: games,
  wins: wins,
  earned: earned,
  delta: delta,
);
