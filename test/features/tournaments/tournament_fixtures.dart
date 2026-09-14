import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// Shared arena fixtures, in the shape of `players_fixtures.dart`.
///
/// One tournament and one standings row, both boring on purpose: a test that
/// asserts on a number should be the only place that number is interesting.
final DateTime fixtureNow = DateTime.utc(2026, 8, 5, 18);

Tournament tournamentFixture({
  String id = 'tourney000001',
  TournamentStatus status = .running,
  DateTime? serverNow,
  int playerCount = 254,
  int boardsLive = 23,
  int chatOnline = 0,
  double prize = 0,
  double sponsorBoost = 0,
  TournamentMe? me,
  String? inviteToken,
  String? sponsorName,
  String? sponsorAccent,
  String? sponsorSlug,
  String? sponsorAbout,
  String? sponsorLogoUrl,
}) {
  final now = serverNow ?? fixtureNow;

  return Tournament(
    id: id,
    name: 'Friday Night Blitz',
    slug: 'fnb9xk2',
    visibility: .public,
    status: status,
    source: .community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: .classic,
    speed: .blitz,
    timeBaseMs: 180000,
    timeIncrementMs: 0,
    startsAt: now.subtract(const Duration(minutes: 20)),
    endsAt: now.add(const Duration(minutes: 40)),
    durationMins: 60,
    playerCount: playerCount,
    maxPlayers: 400,
    minPlayers: 2,
    boardsLive: boardsLive,
    isRated: true,
    allowsVoice: true,
    recordingMode: .off,
    isClubOnly: false,
    minGamesPlayed: 0,
    minReputation: 0,
    prize: TournamentPrizePool(
      model: .free,
      pool: prize,
      entryFee: 0,
      rakeBps: 0,
      places: const [],
      sponsorBoost: sponsorBoost,
      isEscrowed: false,
      isPaidOut: false,
    ),
    inviteToken: inviteToken,
    sponsorName: sponsorName,
    sponsorAccent: sponsorAccent,
    sponsorSlug: sponsorSlug,
    sponsorAbout: sponsorAbout,
    sponsorLogoUrl: sponsorLogoUrl,
    me: me,
    chatOnline: chatOnline,
    serverNow: now,
  );
}

TournamentMe meFixture({
  double prize = 0,
  int? pointsToPrizeZone,
  int? rank = 6,
  int points = 24,
  bool isOnFire = false,
  int? rankDelta,
}) => TournamentMe(
  isJoined: true,
  points: points,
  gamesPlayed: 8,
  isOnFire: isOnFire,
  prize: prize,
  rank: rank,
  pointsToPrizeZone: pointsToPrizeZone,
  rankDelta: rankDelta,
);

TournamentStanding standingFixture({
  int rank = 1,
  int userId = 7,
  String nickname = 'winged004',
  List<int> lastScores = const [2],
  int points = 2,
  int rating = 1467,
  int reputation = 80,
  bool isOnFire = false,
  bool isFollowing = false,
  bool isMe = false,
  double prize = 0,
  int? place,
  String? title,
}) => TournamentStanding(
  rank: rank,
  userId: userId,
  nickname: nickname,
  rating: rating,
  reputation: reputation,
  points: points,
  gamesPlayed: lastScores.length,
  isOnFire: isOnFire,
  lastScores: lastScores,
  prize: prize,
  isMe: isMe,
  isFollowing: isFollowing,
  place: place,
  title: title,
);

TournamentLiveStanding liveRowFixture({
  int rank = 1,
  int userId = 7,
  String nickname = 'winged004',
  int rating = 1467,
  int points = 2,
  List<int> lastScores = const [2],
  bool isOnFire = false,
}) => TournamentLiveStanding(
  rank: rank,
  userId: userId,
  nickname: nickname,
  rating: rating,
  points: points,
  gamesPlayed: lastScores.length,
  isOnFire: isOnFire,
  lastScores: lastScores,
);

TournamentLiveStandings liveFrameFixture({
  String id = 'tourney000001',
  TournamentStatus status = .running,
  DateTime? serverNow,
  int playerCount = 300,
  int boardsLive = 41,
  int chatOnline = 12,
  int version = 2,
  List<TournamentLiveStanding> standings = const [],
}) {
  final now = serverNow ?? fixtureNow.add(const Duration(minutes: 5));

  return TournamentLiveStandings(
    id: id,
    status: status,
    serverNow: now,
    startsAt: now.subtract(const Duration(minutes: 25)),
    endsAt: now.add(const Duration(minutes: 35)),
    playerCount: playerCount,
    boardsLive: boardsLive,
    chatOnline: chatOnline,
    version: version,
    standings: standings,
  );
}

TournamentStandingsPage standingsPageFixture({
  List<TournamentStanding> items = const [],
  int total = 254,
  int paidPlaces = 0,
}) => TournamentStandingsPage(
  items: items,
  total: total,
  page: 0,
  size: 25,
  paidPlaces: paidPlaces,
  serverNow: fixtureNow,
);
