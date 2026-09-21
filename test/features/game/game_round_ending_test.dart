// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_round_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game_round_model.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_state_extensions.dart';

/// The series ended on time in round 2; round 1 was a draw the players agreed
/// to. Picking round 1 in the analysis rail used to read "Draw" over
/// "A K ran out of time", because the projection kept the game's reason.
GameState _series() => GameState(
  id: 'g1',
  receivedAt: DateTime(2026, 9, 16, 17, 40),
  status: .timedOut,
  winnerSide: .black,
  conclusionReason: .timeout,
  currentRoundNumber: 2,
);

void main() {
  test("a round's own ending comes off the wire", () {
    final round = gameRoundModelToGameRound(
      const GameRoundModel(
        number: 1,
        status: .DRAW,
        conclusionReason: .AGREEMENT,
        concludedBy: 'Moykin',
      ),
    );

    expect(round.conclusionReason, GameConclusionReason.agreement);
    expect(round.concludedBy, 'Moykin');
  });

  test(
    'GR-ROUND-06: a past round is projected with its own ending, not the current one',
    () {
      const round1 = GameRound(
        number: 1,
        status: .drawn,
        conclusionReason: .agreement,
        concludedBy: 'Moykin',
      );

      final projected = _series().forRound(round1);

      expect(projected.status, GameStatus.drawn);
      expect(projected.winnerSide, isNull);
      expect(projected.conclusionReason, GameConclusionReason.agreement);
      expect(projected.concludedBy, 'Moykin');
    },
  );

  test(
    'a round that recorded no ending falls back to its status, not the game\'s reason',
    () {
      // Rounds played before the server stamped a reason: the label must come
      // from the status rather than borrow the current round's reason.
      const round1 = GameRound(number: 1, status: .drawn);

      final projected = _series().forRound(round1);

      expect(projected.conclusionReason, isNull);
      expect(projected.concludedBy, isNull);
    },
  );

  test('without a round list the game itself is what there is', () {
    final projected = _series().forRound(null);

    expect(projected.status, GameStatus.timedOut);
    expect(projected.conclusionReason, GameConclusionReason.timeout);
  });
}
