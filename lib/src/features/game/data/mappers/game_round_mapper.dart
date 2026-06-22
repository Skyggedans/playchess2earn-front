import 'package:playchess2earn/src/features/game/data/models/game_round_model.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';

GameRound gameRoundModelToGameRound(GameRoundModel model) {
  return GameRound(
    number: model.number,
    status: switch (model.status) {
      'CANCEL' => .aborted,
      'DRAW' => .drawn,
      'FINISH' => .finished,
      'RESIGN' => .resigned,
      'TIMEOUT' => .timedOut,
      _ => null,
    },
    winnerSide: switch (model.winnerSide) {
      'WHITE' => .white,
      'BLACK' => .black,
      _ => null,
    },
    fen: model.fen,
  );
}
