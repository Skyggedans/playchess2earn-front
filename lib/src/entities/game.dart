import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/types/types.dart';

part 'game.freezed.dart';

@Freezed(
  fromJson: false,
  toJson: false,
)
class Game with _$Game {
  const factory Game({
    required String id,
    required Money bet,
    required GameKind kind,
    required GameSide side,
    required Duration time,
    required GameTimeLimit timeLimit,
    required GameType type,
    required bool recordable,
    String? creatorNickname,
    DateTime? createdAt,
    User? creator,
    int? ratingRangeMin,
    int? ratingRangeMax,
    GameStatus? status,
    Duration? timeIncrement,
    User? whitePlayer,
    User? blackPlayer,
    bool? whitePlayerOnline,
    bool? blackPlayerOnline,
    Money? commission,
    String? nicknameToChallenge,
  }) = _Game;

  factory Game.defaults() => Game(
        id: '',
        bet: Money.fromNum(0, code: 'USDT'),
        creatorNickname: '',
        ratingRangeMin: 0,
        ratingRangeMax: 0,
        kind: GameKind.public,
        recordable: false,
        side: GameSide.black,
        time: const Duration(),
        timeLimit: GameTimeLimit.unlimited,
        type: GameType.classic,
      );
}
