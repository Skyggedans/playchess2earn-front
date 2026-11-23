import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/enums/profile_game_conclusion_reason.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';

/// A [ProfileUser] for the widget tests, ported from `design/profile-data.jsx`.
///
/// It lives here rather than in `lib/` because the profile widgets no longer
/// have a branch that renders a fixture: they read their providers, and a
/// missing figure is drawn as a dash. Nothing in the app can reach these
/// values any more, which is the point.
///
/// A builder rather than `copyWith` on a shared const, deliberately — the
/// `??`-based `copyWith` this replaces is what let an unanswered request
/// inherit somebody else's numbers, and reintroducing one here would make the
/// tests agree with a bug the app no longer has.
ProfileUser profileUserFixture({
  String name = 'winged004',
  String title = 'CM',
  String country = 'Kyiv, Ukraine',
  String member = 'Jun 4, 2021',
  String active = 'Online now',
  bool isOnline = true,
  int? rating = 1263,
  int? reputation = 92,
  ReputationBand? reputationBand = ReputationBand.excellent,
  int? games = 4101,
  String? timePlayed = '17 d 13 h',
  String completed = '96%',
  int? earned = 1240,
  int? followers = 127,
}) => ProfileUser(
  name: name,
  title: title,
  country: country,
  member: member,
  active: active,
  isOnline: isOnline,
  rating: rating,
  reputation: reputation,
  reputationBand: reputationBand,
  games: games,
  timePlayed: timePlayed,
  completed: completed,
  earned: earned,
  followers: followers,
);

/// One row of a profile's history — one finished ROUND (EG-490): a staked
/// series is several rows under the same game [id], told apart by
/// [roundNumber]. The defaults are a single-round blitz game the profile user
/// won as white.
ProfileGame profileGameFixture({
  String id = 'g-1',
  String opponent = 'qwerty56',
  GameSide side = .white,
  GameSide? winnerSide = .white,
  required DateTime playedAt,
  int roundNumber = 1,
  int roundCount = 1,
  bool isAnnulled = false,
  double money = 10,
  int ratingDelta = 8,
  double stake = 10,
  bool isRated = true,
  GameVariant variant = .classic,
  GameSpeedClass speed = .blitz,
  int timeBase = 300000,
  int timeIncrement = 0,
  int? opponentRating = 1300,
  String? opponentTitle,
  String? finalFen,
  String? lastMove,
  int moveCount = 0,
  ProfileGameConclusionReason? conclusionReason,
}) => ProfileGame(
  id: id,
  variant: variant,
  speed: speed,
  timeBase: timeBase,
  timeIncrement: timeIncrement,
  opponentNickname: opponent,
  opponentRating: opponentRating,
  side: side,
  winnerSide: winnerSide,
  ratingDelta: ratingDelta,
  stake: stake,
  money: money,
  isRated: isRated,
  playedAt: playedAt,
  roundNumber: roundNumber,
  roundCount: roundCount,
  isAnnulled: isAnnulled,
  opponentTitle: opponentTitle,
  finalFen: finalFen,
  lastMove: lastMove,
  moveCount: moveCount,
  conclusionReason: conclusionReason,
);
