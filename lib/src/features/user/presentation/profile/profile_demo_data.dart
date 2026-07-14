import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';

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

/// One row in the "What moves the score" reference table. [kind] drives the
/// delta's colour; the rest is reference copy shared by every profile.
typedef RepRule = ({
  RepRuleKind kind,
  String label,
  String delta,
  String who,
  String note,
});

enum RepRuleKind { penalty, recovery }

const List<RepRule> repRules = [
  (
    kind: .penalty,
    label: 'Leaving a game / rage-quit',
    delta: '−3',
    who: 'Automatic',
    note: 'Detected on disconnect without resignation; 5-min grace for '
        'connection loss.',
  ),
  (
    kind: .penalty,
    label: 'Clock stalling',
    delta: '−2',
    who: 'Automatic',
    note: 'Letting a lost clock run out repeatedly (3+ flagged games / week).',
  ),
  (
    kind: .penalty,
    label: 'Chat abuse / harassment',
    delta: '−5',
    who: 'Tribunal',
    note: 'Reported by opponent, confirmed by a 5-reviewer panel.',
  ),
  (
    kind: .penalty,
    label: 'Sandbagging',
    delta: '−15',
    who: 'Tribunal',
    note: 'Deliberately losing rated games to enter lower-stake pools.',
  ),
  (
    kind: .penalty,
    label: 'Win-trading / collusion',
    delta: '−25',
    who: 'Tribunal',
    note: 'Pre-arranged results between accounts; both sides penalized.',
  ),
  (
    kind: .penalty,
    label: 'Multi-accounting',
    delta: '−30',
    who: 'Staff + Tribunal',
    note: 'Device & payment fingerprinting; all linked accounts share the '
        'penalty.',
  ),
  (
    kind: .penalty,
    label: 'Engine assistance',
    delta: '−40',
    who: 'Auto + Tribunal',
    note: 'Engine-match analysis triggers a case; winnings frozen until '
        'verdict.',
  ),
  (
    kind: .recovery,
    label: 'Clean rated games',
    delta: '+1 / 10 games',
    who: 'Automatic',
    note: 'No reports, no disconnects. Caps at your band ceiling.',
  ),
  (
    kind: .recovery,
    label: 'Penalty decay',
    delta: 'expires',
    who: 'Automatic',
    note: 'Minor penalties (−5 and below) expire after 90 clean days.',
  ),
  (
    kind: .recovery,
    label: 'Successful appeal',
    delta: 'full refund',
    who: 'Tribunal',
    note: 'Overturned verdict restores score and unfreezes funds.',
  ),
];

/// 12-month score histories for the two demo profiles (oldest → newest).
const List<int> repHistoryMe = [86, 87, 87, 88, 84, 85, 86, 88, 89, 90, 91, 92];
const List<int> repHistoryThem = [80, 81, 78, 79, 74, 59, 61, 63, 66, 68, 70, 71];

/// Builds a demo [Reputation] whose trend ends at [history].last, one point per
/// month up to the current month. Used when no real user id is available.
Reputation demoReputation(List<int> history) {
  final now = DateTime.now();

  final points = history.indexed
      .map(
        (e) => ReputationTrendPoint(
          at: DateTime(now.year, now.month - (history.length - 1 - e.$1)),
          score: e.$2,
        ),
      )
      .toList();

  return Reputation(score: history.last, trend: points);
}

/// Demo reputation history for the own-profile view (auto / system events).
final List<ReputationEvent> repEventsMe = [
  ReputationEvent(
    id: 1,
    delta: 2,
    reason: 'Clean play bonus — 120 rated games without a report',
    source: .system,
    createdAt: DateTime(2026, 6, 2),
  ),
  ReputationEvent(
    id: 2,
    delta: 1,
    reason: 'Clean play bonus',
    source: .system,
    createdAt: DateTime(2026, 4, 18),
  ),
  ReputationEvent(
    id: 3,
    delta: 3,
    reason: 'Penalty expired — “Leaving a game” decayed after 90 clean days',
    source: .system,
    createdAt: DateTime(2026, 2, 7),
  ),
  ReputationEvent(
    id: 4,
    delta: -3,
    reason: 'Left a game without resigning vs frosted_bishop',
    source: .auto,
    createdAt: DateTime(2025, 11, 4),
  ),
  ReputationEvent(
    id: 5,
    delta: 1,
    reason: 'Clean play bonus',
    source: .system,
    createdAt: DateTime(2025, 9, 30),
  ),
];

/// Demo reputation history for a visited profile (includes Tribunal cases).
final List<ReputationEvent> repEventsThem = [
  ReputationEvent(
    id: 6,
    delta: 2,
    reason: 'Clean play bonus — 90 days without incidents',
    source: .system,
    createdAt: DateTime(2026, 5, 21),
  ),
  ReputationEvent(
    id: 7,
    delta: 2,
    reason: 'Clean play bonus',
    source: .system,
    createdAt: DateTime(2026, 3, 2),
  ),
  ReputationEvent(
    id: 8,
    delta: -5,
    reason: 'Chat abuse confirmed by Tribunal',
    source: .tribunal,
    caseId: 1482,
    createdAt: DateTime(2025, 10, 12),
  ),
  ReputationEvent(
    id: 9,
    delta: -15,
    reason: 'Sandbagging confirmed by Tribunal',
    source: .tribunal,
    caseId: 1417,
    createdAt: DateTime(2025, 10, 3),
  ),
  ReputationEvent(
    id: 10,
    delta: -2,
    reason: 'Clock stalling (3 flagged games)',
    source: .auto,
    createdAt: DateTime(2025, 7, 20),
  ),
];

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
    int? followers,
    String? country,
    String? member,
    String? active,
    bool? isOnline,
    String? timePlayed,
    String? completed,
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
      timePlayed: timePlayed ?? this.timePlayed,
      completed: completed ?? this.completed,
      earned: earned,
      followers: followers ?? this.followers,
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
  return List<int?>.generate(52, (i) {
    if (i < startWeek) return null;

    final t = i - startWeek;
    final len = 52 - startWeek;
    final p = len > 1 ? t / (len - 1) : 1.0;
    final ease = 1 - math.pow(1 - p, 3);
    final s = ((seed * 73 + i * 37) * 2654435761) & 0xffffffff;
    final noise = ((s >> 13) % 31 - 15) * (1 - p * 0.75);
    final wave = math.sin(t / 4.2 + seed) * 14 * (1 - p * 0.5);
    final v = 1500 + (target - 1500) * ease + (t == 0 ? 0 : noise + wave);

    return (i == 51 ? target : v).round();
  });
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

// ---- tribunal demo (used by widget tests via provider overrides) -----------

/// Three open cases mirroring `design/profile-data.jsx` TRIBUNAL_OPEN.
List<TribunalCase> demoOpenCases() => [
  TribunalCase(
    id: 1521,
    type: .engineAssistance,
    title: 'Engine assistance',
    stake: 50,
    accusedMasked: 'k*****r99',
    evidence: '94% engine match across 4 games · avg move time 4.1 s flat',
    votesIn: 3,
    votesNeeded: 5,
    closesAt: DateTime.now().add(const Duration(hours: 14)),
    canReview: false,
    hasVoted: false,
  ),
  TribunalCase(
    id: 1524,
    type: .chatAbuse,
    title: 'Chat abuse',
    stake: 5,
    accusedMasked: 'd*****t12',
    evidence: 'Chat transcript attached · 2 prior warnings',
    votesIn: 1,
    votesNeeded: 5,
    closesAt: DateTime.now().add(const Duration(days: 2)),
    canReview: false,
    hasVoted: false,
  ),
  TribunalCase(
    id: 1526,
    type: .sandbagging,
    title: 'Sandbagging',
    stake: 10,
    accusedMasked: 'm*****o45',
    evidence: 'Rating −410 in 30 games, then entered \$2 pool and won 18 straight',
    votesIn: 4,
    votesNeeded: 5,
    closesAt: DateTime.now().add(const Duration(hours: 6)),
    canReview: false,
    hasVoted: false,
  ),
];

/// Resolved cases with full public panels (TRIBUNAL_RESOLVED).
final List<TribunalResolvedCase> demoVerdictArchive = [
  TribunalResolvedCase(
    id: 1482,
    type: .chatAbuse,
    title: 'Chat abuse',
    accused: 'vasilisa_andrevna',
    resolvedAt: DateTime(2025, 10, 12),
    verdict: .guilty,
    penaltySummary: '−5 reputation · 7-day chat mute',
    agree: 5,
    total: 5,
    panel: [
      (
        nickname: 'silentrook88',
        accuracyPct: 96,
        vote: VoteChoice.guilty,
        rationale:
            'Transcript is unambiguous; second offense in 6 months. Standard −5 applies.',
      ),
      (
        nickname: 'queens_gambit_irl',
        accuracyPct: 93,
        vote: VoteChoice.guilty,
        rationale: 'Clear violation of chat rules §3.2. No provocation in the log.',
      ),
      (
        nickname: 'mate_in_won',
        accuracyPct: 91,
        vote: VoteChoice.guilty,
        rationale: 'Matches prior warning pattern. Mute is proportionate.',
      ),
    ].map(_panelist).toList(),
  ),
  TribunalResolvedCase(
    id: 1455,
    type: .engineAssistance,
    title: 'Engine assistance',
    accused: 'h*****k77',
    resolvedAt: DateTime(2025, 11, 1),
    verdict: .notGuilty,
    penaltySummary: 'Case dismissed · reporter notified',
    agree: 5,
    total: 5,
    panel: [
      (
        nickname: 'kingslayer_x',
        accuracyPct: 97,
        vote: VoteChoice.notGuilty,
        rationale:
            'The whole game is Najdorf theory + a forced endgame. Accuracy alone proves nothing.',
      ),
      (
        nickname: 'frosted_bishop',
        accuracyPct: 89,
        vote: VoteChoice.notGuilty,
        rationale: 'Move times vary naturally; no flat-timing signature.',
      ),
    ].map(_panelist).toList(),
  ),
];

TribunalPanelist _panelist(
  ({String nickname, int accuracyPct, VoteChoice vote, String rationale}) p,
) => TribunalPanelist(
  nickname: p.nickname,
  accuracyPct: p.accuracyPct,
  vote: p.vote,
  rationale: p.rationale,
);

const TribunalEligibility _demoEligibility = TribunalEligibility(
  reputationHave: 92,
  reputationNeed: 90,
  gamesHave: 4101,
  gamesNeed: 500,
  accountAgeMonthsHave: 60,
  accountAgeMonthsNeed: 6,
  meetsAll: true,
);

/// An active moderator (status card with accuracy + reviewed count).
const TribunalModeratorStatus demoModeratorStatus = TribunalModeratorStatus(
  isModerator: true,
  accuracyPct: 94,
  reviewedCount: 117,
  eligibility: _demoEligibility,
);

/// An eligible player who is not yet a moderator (checklist all ticked).
const TribunalModeratorStatus demoEligibleNonModerator = TribunalModeratorStatus(
  isModerator: false,
  eligibility: _demoEligibility,
);
