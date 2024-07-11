import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';

part 'game.freezed.dart';

@Freezed(
  fromJson: false,
  toJson: false,
)
class Game with _$Game {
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
        bet: Money.fromNum(0, code: 'USDT'),
        creatorNickname: '',
        opponentRatingRangeMin: 0,
        opponentRatingRangeMax: 0,
        type: GameType.public,
        rating: GameRating.casual,
        recordable: true,
        side: GameSideSelection.random,
        time: const Duration(),
        timeIncrement: const Duration(),
        timeLimit: GameTimeLimit.unlimited,
        variant: GameVariant.classic,
      );
}
