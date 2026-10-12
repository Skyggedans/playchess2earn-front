// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_round_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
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

  test(
    'a round ending this build does not know reads as none, and the round list still loads',
    () {
      // A build that threw on it lost the whole round list of the game, and
      // with it the round history and the analysis board's rounds.
      final round = GameRoundModel.fromJson({
        'number': 1,
        'status': 'DRAW',
        'conclusionReason': 'SOMETHING_NEW',
      });

      expect(round.conclusionReason, isNull);
      expect(round.status, GameStateModelStatus.DRAW);
    },
  );

  test('a past round is projected on the position it ended on', () {
    // Whose flag fell on a drawn flag is read off it: the side to move.
    const round1 = GameRound(
      number: 1,
      status: .drawn,
      conclusionReason: .timeoutInsufficientMaterial,
      fen: '6k1/R7/Q3P3/8/8/8/PPP2PP1/RN2KBN1 w Q - 1 17',
    );

    final projected = _series()
        .copyWith(fen: 'r7/4k3/8/8/8/4K3/8/8 b - - 1 18')
        .forRound(round1);

    expect(projected.fen, round1.fen);
  });

  test("a round's own players come off the wire", () {
    final round = gameRoundModelToGameRound(
      const GameRoundModel(
        number: 1,
        status: .RESIGN,
        whitePlayerNickname: 'alice',
        blackPlayerNickname: 'bob',
        annulled: true,
      ),
    );

    expect(round.whitePlayerNickname, 'alice');
    expect(round.blackPlayerNickname, 'bob');
    expect(round.isAnnulled, isTrue);
  });

  test('a past round is projected with the players who sat in it', () {
    // Every rematch swaps the colours (EG-501): alice is black in round 2,
    // but she played round 1 as white.
    final series = _series().copyWith(
      whitePlayerNickname: 'bob',
      blackPlayerNickname: 'alice',
      ownSide: .black,
      isSpectator: false,
    );
    const round1 = GameRound(
      number: 1,
      status: .resigned,
      winnerSide: .white,
      whitePlayerNickname: 'alice',
      blackPlayerNickname: 'bob',
    );

    final projected = series.forRound(round1);

    expect(projected.whitePlayerNickname, 'alice');
    expect(projected.blackPlayerNickname, 'bob');
    expect(projected.ownSide, GameSide.white);
  });

  test('a round from a server that names no seats keeps the game\'s', () {
    final series = _series().copyWith(
      whitePlayerNickname: 'bob',
      blackPlayerNickname: 'alice',
      ownSide: .black,
      isSpectator: false,
    );
    const round1 = GameRound(number: 1, status: .resigned, winnerSide: .white);

    final projected = series.forRound(round1);

    expect(projected.whitePlayerNickname, 'bob');
    expect(projected.blackPlayerNickname, 'alice');
    expect(projected.ownSide, GameSide.black);
  });

  test('without a round list the game itself is what there is', () {
    final projected = _series().forRound(null);

    expect(projected.status, GameStatus.timedOut);
    expect(projected.conclusionReason, GameConclusionReason.timeout);
  });
}
