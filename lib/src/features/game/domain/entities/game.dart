import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

part 'game.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class Game with _$Game {
  const factory Game({
    required String id,
    required Money bet,
    required GameType type,
    required GameSideSelection side,
    required Duration time,
    required Duration timeIncrement,
    required GameTimeLimit timeLimit,
    required GameVariant variant,
    required GameRating rating,
    required bool recordable,
    String? fen,
    String? creatorNickname,
    DateTime? createdAt,
    User? creator,
    int? opponentRatingRangeMin,
    int? opponentRatingRangeMax,
    LobbyStatus? status,
    User? whitePlayer,
    User? blackPlayer,
    bool? whitePlayerOnline,
    bool? blackPlayerOnline,
    bool? creatorOnline,
    Money? commission,
    String? nicknameToChallenge,
    int? position,
  }) = _Game;

  factory Game.defaults() => Game(
    id: '',
    bet: Money.fromNum(0, isoCode: 'USDT'),
    creatorNickname: '',
    opponentRatingRangeMin: 0,
    opponentRatingRangeMax: 0,
    type: .public,
    rating: .casual,
    recordable: true,
    side: .random,
    time: const Duration(),
    timeIncrement: const Duration(),
    timeLimit: .unlimited,
    variant: .classic,
  );

  /// A ready-to-play starting point for composing a new game: a small USDT
  /// stake, a 3+0 blitz clock and an opponent-rating range open both ways.
  /// Used to seed the new-game draft so the create-game form opens with
  /// sensible values. No increment by default (EG-826): adding one is the
  /// player's choice.
  factory Game.smartDefaults() => Game.defaults().copyWith(
    bet: Money.fromNum(10, isoCode: 'USDT'),
    timeLimit: .limited,
    time: const Duration(minutes: 3),
    timeIncrement: Duration.zero,
    // Open both ways: the range is now a rule the server enforces
    // (GR-PRES-19), so narrowing it is the creator's choice, never a default
    // that quietly shuts players out of a lobby with few of them in it.
    opponentRatingRangeMin: -750,
    opponentRatingRangeMax: 750,
  );
}
