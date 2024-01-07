import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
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
    // required int timePerMove,
    required GameKind kind,
    required GameRecordingMode recordingMode,
    required GameSide side,
    required GameStatus status,
    required Duration time,
    required GameType type,
    required String creatorNickname,
    int? ratingRangeMin,
    int? ratingRangeMax,
    String? whitePlayer,
    String? blackPlayer,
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
        recordingMode: GameRecordingMode.none,
        side: GameSide.black,
        status: GameStatus.waiting,
        time: const Duration(),
        type: GameType.classic,
      );
}
