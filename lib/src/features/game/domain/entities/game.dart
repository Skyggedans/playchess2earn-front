import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_rating.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_type.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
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
  /// stake, a 3+2 blitz clock and a ±250 opponent-rating band. Used to seed the
  /// new-game draft so the create-game form opens with sensible values.
  factory Game.smartDefaults() => Game.defaults().copyWith(
    bet: Money.fromNum(10, isoCode: 'USDT'),
    timeLimit: .limited,
    time: const Duration(minutes: 3),
    timeIncrement: const Duration(seconds: 2),
    opponentRatingRangeMin: -250,
    opponentRatingRangeMax: 250,
  );
}
