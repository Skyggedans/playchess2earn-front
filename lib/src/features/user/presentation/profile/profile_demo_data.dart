import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

// Demo content for the Profile page, ported from design/profile-data.jsx.
//
// The profile design surfaces far more than the backend exposes today
// (reputation, sponsorships, rich rating history, activity feed). Until those
// APIs land this file is the single source of static content, mirroring the
// `home` blocks' local-stub pattern. Two identities are modelled: ME (own
// profile) and THEM (a visited profile).
// TODO(profile): replace with real data once the profile/stats APIs exist.

/// A social link shown in the "About" card.
typedef ProfileSocial = ({ProfileSocialKind kind, String label, String handle});

enum ProfileSocialKind { twitch, youtube, x, discord }

/// One reputation band — score floor, label, colour and the perks/limits it
/// carries. Bands drive consequences across the product.
typedef RepBand = ({int min, String label, Color color, String perks});

const List<RepBand> repBands = [
  (
    min: 90,
    label: 'Excellent',
    color: Palette.green,
    perks:
        'Priority matchmaking · −20% service fee · instant withdrawals · '
        'tribunal eligibility',
  ),
  (
    min: 70,
    label: 'Good',
    color: Palette.yellow,
    perks: 'Standard access to all stakes and tournaments',
  ),
  (
    min: 50,
    label: 'Warning',
    color: Color(0xFFF0A13B),
    perks:
        'Stake capped at \$10 · withdrawals held 48 h · warning shown to '
        'opponents',
  ),
  (
    min: 30,
    label: 'Restricted',
    color: Palette.red,
    perks:
        'No tournaments · escrow-only payouts · profile flagged · '
        're-verification required',
  ),
  (
    min: 0,
    label: 'Suspended',
    color: Palette.red,
    perks: 'Account locked · funds frozen pending review · appeal via Tribunal',
  ),
];

RepBand repBandFor(int score) => repBands.firstWhere((b) => score >= b.min);

/// A single game-type's rating history and metadata.
typedef RatingMode = ({
  String name,
  int games,
  bool isPlayed,
  Color color,
  List<int?> series,
});

/// One row in the games history / recent-games list.
typedef RecentGame = ({
  String id,
  String mode,
  String timeControl,
  GameKind kind,
  bool isWhite,
  String opponent,
  int opponentRating,
  GameResult result,
  double money,
  int ratingDelta,
  String date,
  String? tournament,
  bool isBookmarked,
});

enum GameKind { casual, rated, tournament }

enum GameResult { win, loss, draw }

/// A friend tile in the overview rail / preview grid.
typedef FriendPreview = ({String name, String title, FriendStatus status});

enum FriendStatus { online, playing, off }

/// One entry in the "Latest activity" rail card.
typedef ActivityItem = ({String date, String text, String delta});

/// One pending challenge in the own-profile rail card.
typedef Challenge = ({
  String opponent,
  int rating,
  String mode,
  String timeControl,
  int stake,
});

/// The full demo view-model backing the Profile page.
class ProfileUser {
  const ProfileUser({
    required this.name,
    required this.realName,
    required this.title,
    required this.country,
    required this.member,
    required this.active,
    required this.isOnline,
    required this.games,
    required this.timePlayed,
    required this.completed,
    required this.earned,
    required this.followers,
    required this.friendsCount,
    required this.rating,
    required this.ratingTrend,
    required this.reputation,
    required this.about,
    required this.socials,
  });

  final String name;
  final String realName;
  final String title;
  final String country;
  final String member;
  final String active;
  final bool isOnline;
  final int games;
  final String timePlayed;
  final String completed;
  final int earned;
  final int followers;
  final int friendsCount;
  final int rating;
  final int ratingTrend;
  final int reputation;
  final String about;
  final List<ProfileSocial> socials;

  ProfileUser copyWith({
    String? name,
    int? rating,
    int? reputation,
    int? games,
    int? friendsCount,
    String? country,
    String? member,
    String? active,
    bool? isOnline,
  }) {
    return ProfileUser(
      name: name ?? this.name,
      realName: realName,
      title: title,
      country: country ?? this.country,
      member: member ?? this.member,
      active: active ?? this.active,
      isOnline: isOnline ?? this.isOnline,
      games: games ?? this.games,
      timePlayed: timePlayed,
      completed: completed,
      earned: earned,
      followers: followers,
      friendsCount: friendsCount ?? this.friendsCount,
      rating: rating ?? this.rating,
      ratingTrend: ratingTrend,
      reputation: reputation ?? this.reputation,
      about: about,
      socials: socials,
    );
  }
}

const ProfileUser profileMe = ProfileUser(
  name: 'winged004',
  realName: 'Lucas Anderson',
  title: 'CM',
  country: 'Kyiv, Ukraine',
  member: 'Jun 4, 2021',
  active: 'Active 26 minutes ago',
  isOnline: true,
  games: 4101,
  timePlayed: '17 d 13 h',
  completed: '96%',
  earned: 1240,
  followers: 127,
  friendsCount: 23,
  rating: 1263,
  ratingTrend: 23,
  reputation: 92,
  about:
      "I've been a passionate chess enthusiast since 2012. Chess for me is "
      "more than a game; it's a journey into the world of strategy, patience, "
      "and intellectual prowess. My favorite opening is the King's Gambit.",
  socials: [
    (kind: .twitch, label: 'Twitch', handle: 'winged_chess'),
    (kind: .youtube, label: 'YouTube', handle: 'Winged Chess'),
    (kind: .x, label: 'X', handle: '@winged004'),
    (kind: .discord, label: 'Discord', handle: 'winged004'),
  ],
);

const ProfileUser profileThem = ProfileUser(
  name: 'vasilisa_andrevna',
  realName: 'Vasilisa Andreeva',
  title: '',
  country: 'Tbilisi, Georgia',
  member: 'Mar 12, 2022',
  active: 'Online now',
  isOnline: true,
  games: 3890,
  timePlayed: '11 d 2 h',
  completed: '91%',
  earned: 314,
  followers: 64,
  friendsCount: 41,
  rating: 2263,
  ratingTrend: 23,
  reputation: 71,
  about:
      'Blitz addict. I play for the win, not for the draw. Streaming most '
      'evenings.',
  socials: [
    (kind: .twitch, label: 'Twitch', handle: 'vasilisa_plays'),
    (kind: .x, label: 'X', handle: '@vasilisa_a'),
  ],
);

// ---- rating series ----------------------------------------------------------

const int _defaultRating = 1500;

/// Deterministic "lichess-like" weekly rating walk (52 points). A mode's line
/// begins at the default 1500 with its first rated game (null before that),
/// swings while provisional, then settles toward [target]. Ported verbatim from
/// the design generator so range-switching matches the mockup.
List<int?> _walk(int seed, int startWeek, int target) {
  final out = <int?>[];

  for (var i = 0; i < 52; i++) {
    if (i < startWeek) {
      out.add(null);

      continue;
    }

    final t = i - startWeek;
    final len = 52 - startWeek;
    final p = len > 1 ? t / (len - 1) : 1.0;
    final ease = 1 - math.pow(1 - p, 3);
    final s = ((seed * 73 + i * 37) * 2654435761) & 0xffffffff;
    final noise = ((s >> 13) % 31 - 15) * (1 - p * 0.75);
    final wave = math.sin(t / 4.2 + seed) * 14 * (1 - p * 0.5);
    final v = 1500 + (target - 1500) * ease + (t == 0 ? 0 : noise + wave);

    out.add((i == 51 ? target : v).round());
  }

  return out;
}

final List<int?> _flatSeries = List<int?>.filled(52, _defaultRating);

/// All game types in Figma order. Unplayed modes render a dashed flat line.
final List<RatingMode> ratingModes = [
  (
    name: 'Ultrabullet',
    games: 540,
    isPlayed: true,
    color: const Color(0xFF7B6CF0),
    series: _walk(97, 10, 1612),
  ),
  (
    name: 'Bullet',
    games: 4101,
    isPlayed: true,
    color: Palette.yellow,
    series: _walk(11, 0, 1247),
  ),
  (
    name: 'Blitz',
    games: 111,
    isPlayed: true,
    color: Palette.blue,
    series: _walk(23, 2, 1181),
  ),
  (
    name: 'Rapid',
    games: 89,
    isPlayed: true,
    color: Palette.green,
    series: _walk(37, 5, 1684),
  ),
  (
    name: 'Classic',
    games: 12,
    isPlayed: true,
    color: const Color(0xFFB06EF0),
    series: _walk(51, 26, 1186),
  ),
  (
    name: 'Crazyhouse',
    games: 56,
    isPlayed: true,
    color: Palette.red,
    series: _walk(67, 18, 1180),
  ),
  (
    name: 'Chess960',
    games: 31,
    isPlayed: true,
    color: const Color(0xFF3FB9D6),
    series: _walk(83, 32, 1548),
  ),
  (
    name: 'King of the Hill',
    games: 0,
    isPlayed: false,
    color: const Color(0xFF4F7DF0),
    series: _flatSeries,
  ),
  (
    name: 'Three-check',
    games: 0,
    isPlayed: false,
    color: const Color(0xFFD9C33F),
    series: _flatSeries,
  ),
  (
    name: 'Antichess',
    games: 0,
    isPlayed: false,
    color: const Color(0xFF46B889),
    series: _flatSeries,
  ),
  (
    name: 'Atomic',
    games: 0,
    isPlayed: false,
    color: const Color(0xFFE08C3A),
    series: _flatSeries,
  ),
  (
    name: 'Horde',
    games: 0,
    isPlayed: false,
    color: const Color(0xFFE85D75),
    series: _flatSeries,
  ),
  (
    name: 'Racing Kings',
    games: 0,
    isPlayed: false,
    color: const Color(0xFF6FC3E8),
    series: _flatSeries,
  ),
];

/// Trailing-weeks count for each time range chip.
const List<({String key, String label, int points})> ratingRanges = [
  (key: '30d', label: 'Last 30 days', points: 5),
  (key: '3m', label: 'Last 3 months', points: 13),
  (key: '6m', label: 'Last 6 months', points: 26),
  (key: '1y', label: 'Last year', points: 52),
];

// ---- games history ----------------------------------------------------------

/// The full game history backing the Games tab (ported from `PRO_GAMES`).
const List<RecentGame> fullGames = [
  (
    id: 'g0',
    mode: 'Blitz',
    timeControl: '5+8',
    kind: .rated,
    isWhite: true,
    opponent: 'qwerty56',
    opponentRating: 1467,
    result: .win,
    money: 17,
    ratingDelta: 12,
    date: 'Jun 10, 18:42',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g1',
    mode: 'Crazyhouse',
    timeControl: '5+8',
    kind: .tournament,
    isWhite: false,
    opponent: 'susanin',
    opponentRating: 1502,
    result: .win,
    money: 22,
    ratingDelta: 9,
    date: 'Jun 9, 20:02',
    tournament: 'Monthly of Prize',
    isBookmarked: true,
  ),
  (
    id: 'g2',
    mode: 'Crazyhouse',
    timeControl: '5+8',
    kind: .tournament,
    isWhite: true,
    opponent: 'frosted_bishop',
    opponentRating: 2388,
    result: .loss,
    money: 0,
    ratingDelta: -7,
    date: 'Jun 9, 19:31',
    tournament: 'Monthly of Prize',
    isBookmarked: false,
  ),
  (
    id: 'g3',
    mode: 'Bullet',
    timeControl: '1+0',
    kind: .rated,
    isWhite: false,
    opponent: 'susanin',
    opponentRating: 1502,
    result: .loss,
    money: -10,
    ratingDelta: -8,
    date: 'Jun 9, 21:13',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g4',
    mode: 'Rapid',
    timeControl: '10+5',
    kind: .rated,
    isWhite: true,
    opponent: 'grasevandir',
    opponentRating: 1263,
    result: .win,
    money: 17,
    ratingDelta: 11,
    date: 'Jun 5, 19:21',
    tournament: null,
    isBookmarked: true,
  ),
  (
    id: 'g5',
    mode: 'Blitz',
    timeControl: '3+2',
    kind: .casual,
    isWhite: false,
    opponent: 'pawn_stars99',
    opponentRating: 1733,
    result: .win,
    money: 0,
    ratingDelta: 0,
    date: 'Jun 4, 23:05',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g6',
    mode: 'Blitz',
    timeControl: '5+8',
    kind: .rated,
    isWhite: true,
    opponent: 'qwerty56',
    opponentRating: 1467,
    result: .draw,
    money: 0.5,
    ratingDelta: 1,
    date: 'Jun 4, 22:40',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g7',
    mode: 'Chess960',
    timeControl: '5+3',
    kind: .casual,
    isWhite: false,
    opponent: 'gambit_grandma',
    opponentRating: 1624,
    result: .loss,
    money: 0,
    ratingDelta: 0,
    date: 'Jun 3, 21:18',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g8',
    mode: 'Bullet',
    timeControl: '1+0',
    kind: .tournament,
    isWhite: true,
    opponent: 'kingslayer_x',
    opponentRating: 2734,
    result: .loss,
    money: 0,
    ratingDelta: -4,
    date: 'Jun 1, 18:12',
    tournament: 'PNWCC Bullet WC',
    isBookmarked: true,
  ),
  (
    id: 'g9',
    mode: 'Bullet',
    timeControl: '1+0',
    kind: .tournament,
    isWhite: false,
    opponent: 'endgame_andy',
    opponentRating: 1798,
    result: .win,
    money: 8,
    ratingDelta: 6,
    date: 'Jun 1, 17:48',
    tournament: 'PNWCC Bullet WC',
    isBookmarked: false,
  ),
  (
    id: 'g10',
    mode: 'Rapid',
    timeControl: '10+5',
    kind: .rated,
    isWhite: true,
    opponent: 'bluebear234',
    opponentRating: 2051,
    result: .win,
    money: 17,
    ratingDelta: 14,
    date: 'May 30, 20:55',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g11',
    mode: 'Blitz',
    timeControl: '5+8',
    kind: .casual,
    isWhite: false,
    opponent: 'mate_in_won',
    opponentRating: 2143,
    result: .draw,
    money: 0,
    ratingDelta: 0,
    date: 'May 29, 22:33',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g12',
    mode: 'Bullet',
    timeControl: '1+0',
    kind: .rated,
    isWhite: true,
    opponent: 'blunderbus',
    opponentRating: 1681,
    result: .win,
    money: 9,
    ratingDelta: 7,
    date: 'May 28, 19:04',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g13',
    mode: 'Blitz',
    timeControl: '5+0',
    kind: .rated,
    isWhite: false,
    opponent: 'rookielord',
    opponentRating: 2087,
    result: .loss,
    money: -10,
    ratingDelta: -9,
    date: 'May 27, 21:47',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g14',
    mode: 'Classic',
    timeControl: '30+0',
    kind: .tournament,
    isWhite: true,
    opponent: 'silentrook88',
    opponentRating: 2611,
    result: .draw,
    money: 5,
    ratingDelta: 2,
    date: 'May 25, 17:30',
    tournament: 'Levitov Chess',
    isBookmarked: true,
  ),
  (
    id: 'g15',
    mode: 'Classic',
    timeControl: '30+0',
    kind: .tournament,
    isWhite: false,
    opponent: 'petrov_pranks',
    opponentRating: 1998,
    result: .win,
    money: 12,
    ratingDelta: 8,
    date: 'May 25, 15:10',
    tournament: 'Levitov Chess',
    isBookmarked: false,
  ),
  (
    id: 'g16',
    mode: 'Crazyhouse',
    timeControl: '3+2',
    kind: .casual,
    isWhite: true,
    opponent: 'tal_ented',
    opponentRating: 1842,
    result: .win,
    money: 0,
    ratingDelta: 0,
    date: 'May 23, 22:15',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g17',
    mode: 'Bullet',
    timeControl: '1+0',
    kind: .rated,
    isWhite: false,
    opponent: 'casual_zugzwang',
    opponentRating: 1887,
    result: .loss,
    money: -5,
    ratingDelta: -6,
    date: 'May 22, 20:38',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g18',
    mode: 'Rapid',
    timeControl: '10+0',
    kind: .rated,
    isWhite: true,
    opponent: 'knightowl_22',
    opponentRating: 1964,
    result: .win,
    money: 17,
    ratingDelta: 10,
    date: 'May 20, 18:52',
    tournament: null,
    isBookmarked: false,
  ),
  (
    id: 'g19',
    mode: 'Blitz',
    timeControl: '3+2',
    kind: .casual,
    isWhite: false,
    opponent: 'novice_neo',
    opponentRating: 1366,
    result: .win,
    money: 0,
    ratingDelta: 0,
    date: 'May 19, 21:26',
    tournament: null,
    isBookmarked: false,
  ),
];

/// The five most recent games shown on the Overview tab.
final List<RecentGame> recentGames = fullGames.take(5).toList();

// ---- rail: friends / activity / challenges ----------------------------------

const List<FriendPreview> friendPreviews = [
  (name: 'kingslayer_x', title: 'GM', status: .playing),
  (name: 'silentrook88', title: 'IM', status: .online),
  (name: 'queens_gambit_irl', title: 'WIM', status: .online),
  (name: 'Night_King96', title: 'FM', status: .playing),
  (name: 'rookielord', title: '', status: .online),
  (name: 'bigbear444', title: '', status: .off),
  (name: 'mate_in_won', title: 'FM', status: .off),
  (name: 'petrov_pranks', title: '', status: .online),
];

const List<ActivityItem> activityItems = [
  (date: 'Jun 9', text: 'Won 4th place in Monthly of Prize', delta: '+\$25.00'),
  (
    date: 'Jun 8',
    text: 'pawn_stars99 joined via your referral link',
    delta: '+\$5.00',
  ),
  (
    date: 'Jun 5',
    text: 'Played 12 Bullet games — 8 wins, 1 draw',
    delta: '+17',
  ),
  (date: 'Jun 2', text: 'Reputation bonus for clean play', delta: '+2 rep'),
];

const List<Challenge> challenges = [
  (
    opponent: 'qwerty56',
    rating: 1467,
    mode: 'Crazyhouse',
    timeControl: '5+8',
    stake: 10,
  ),
  (
    opponent: 'pawn_stars99',
    rating: 1733,
    mode: 'Blitz',
    timeControl: '3+2',
    stake: 5,
  ),
  (
    opponent: 'silentrook88',
    rating: 2611,
    mode: 'Bullet',
    timeControl: '1+0',
    stake: 25,
  ),
];
