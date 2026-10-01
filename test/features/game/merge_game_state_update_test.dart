// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/merge_game_state_update_use_case.dart';

const _merge = MergeGameStateUpdateUseCase();

Money _usdt(String amount) => Money.parse(amount, isoCode: 'USDT');

GameState _live() => GameState(
  id: 'g1',
  receivedAt: DateTime(2026, 8, 8, 12),
  status: .inProgress,
  currentRoundNumber: 1,
  ownSide: .white,
  isSpectator: false,
  disconnectGrace: const Duration(seconds: 20),
  settlementRakeBps: 500,
);

/// The frame that ends the game: it carries what the result settled for.
GameState _finished() => GameState(
  id: 'g1',
  receivedAt: DateTime(2026, 8, 8, 12, 1),
  status: .forfeited,
  currentRoundNumber: 1,
  conclusionReason: .disconnect,
  concludedBy: 'bob',
  winnerSide: .white,
  whiteRatingDelta: 162,
  stakeAmount: _usdt('10'),
  rakeAmount: _usdt('0.50'),
  isSettled: true,
  disconnectGrace: const Duration(seconds: 20),
  settlementRakeBps: 500,
);

void main() {
  test('GR-FRAME-08: a frame without a status keeps the last one', () {
    // Every frame the server sends carries a status; one this build does
    // not know arrives as none, and the board it describes is still live.
    final merged = _merge(
      previous: _live(),
      incoming: GameState(
        receivedAt: DateTime(2026, 8, 8, 12, 2),
        currentRoundNumber: 1,
      ),
    );

    expect(merged.status, GameStatus.inProgress);
  });

  test('the result frame brings the settlement through', () {
    final merged = _merge(previous: _live(), incoming: _finished());

    expect(merged.status, GameStatus.forfeited);
    expect(merged.stakeAmount, _usdt('10'));
    expect(merged.rakeAmount, _usdt('0.50'));
    expect(merged.isSettled, isTrue);
  });

  test('GR-SCORE-05: a later frame cannot wipe what the game settled for', () {
    final settled = _merge(previous: _live(), incoming: _finished());

    // A rematch offer, for instance, says nothing about the finished game's
    // money — the result card is still on screen and must keep its numbers.
    // Same round: the offer is about the board that just finished.
    final rematchOffer = GameState(
      id: 'g1',
      receivedAt: DateTime(2026, 8, 8, 12, 2),
      status: .forfeited,
      currentRoundNumber: 1,
      winnerSide: .white,
      rematchOffered: true,
    );

    final merged = _merge(previous: settled, incoming: rematchOffer);

    expect(merged.stakeAmount, _usdt('10'));
    expect(merged.rakeAmount, _usdt('0.50'));
    expect(merged.isSettled, isTrue);
    expect(merged.whiteRatingDelta, 162);
  });

  test(
    'GR-ROUND-05: a new round carries nothing of how the last one ended',
    () {
      final settled = _merge(previous: _live(), incoming: _finished());

      // The START frame of the rematch round: a fresh board, nothing concluded,
      // nothing settled. Keeping the previous round's values here is how "Draw
      // by agreement" sat under round 2's moves and the card claimed a payout
      // nobody had played for.
      final nextRound = GameState(
        id: 'g1',
        receivedAt: DateTime(2026, 8, 8, 12, 3),
        status: .started,
        currentRoundNumber: 2,
        disconnectGrace: const Duration(seconds: 20),
        settlementRakeBps: 500,
      );

      final merged = _merge(previous: settled, incoming: nextRound);

      expect(merged.currentRoundNumber, 2);
      expect(merged.conclusionReason, isNull);
      expect(merged.concludedBy, isNull);
      expect(merged.stakeAmount, isNull);
      expect(merged.rakeAmount, isNull);
      expect(merged.isSettled, isNull);
      expect(merged.whiteRatingDelta, isNull);
      expect(merged.blackRatingDelta, isNull);
    },
  );

  test(
    'GR-SCORE-02: the frame that ends a round brings the series score with it',
    () {
      final decisive = GameState(
        id: 'g1',
        receivedAt: DateTime(2026, 8, 8, 12, 1),
        status: .resigned,
        currentRoundNumber: 1,
        winnerSide: .black,
        whitePlayerScore: 0,
        blackPlayerScore: 1,
      );

      final merged = _merge(previous: _live(), incoming: decisive);

      expect(merged.whitePlayerScore, 0);
      expect(merged.blackPlayerScore, 1);
    },
  );

  test('a frame that says nothing about the score keeps the last one', () {
    final scored = _live().copyWith(whitePlayerScore: 2, blackPlayerScore: 1);

    // The evaluation frame, an offer — frames from before the score rode on
    // every one of them, or from a server that still omits it.
    final silent = GameState(
      id: 'g1',
      receivedAt: DateTime(2026, 8, 8, 12, 1),
      status: .inProgress,
      currentRoundNumber: 1,
    );

    final merged = _merge(previous: scored, incoming: silent);

    expect(merged.whitePlayerScore, 2);
    expect(merged.blackPlayerScore, 1);
  });

  test(
    'GR-FRAME-06: the grace window and rake rate survive a frame that omits them',
    () {
      final update = GameState(
        id: 'g1',
        receivedAt: DateTime(2026, 8, 8, 12, 1),
        status: .inProgress,
      );

      final merged = _merge(previous: _live(), incoming: update);

      expect(merged.disconnectGrace, const Duration(seconds: 20));
      expect(merged.settlementRakeBps, 500);
    },
  );

  test(
    "the round's start position survives the frames that follow, and not a round change",
    () {
      final snapshot = GameState(
        id: 'g1',
        receivedAt: DateTime(2026, 9, 22, 10, 0),
        status: .inProgress,
        currentRoundNumber: 1,
        startFen: 'bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w KQkq - 0 1',
      );

      final moveFrame = GameState(
        id: 'g1',
        receivedAt: DateTime(2026, 9, 22, 10, 1),
        status: .inProgress,
        currentRoundNumber: 1,
      );

      final nextRound = GameState(
        id: 'g1',
        receivedAt: DateTime(2026, 9, 22, 10, 2),
        status: .started,
        currentRoundNumber: 2,
      );

      final afterMove = const MergeGameStateUpdateUseCase()(
        previous: snapshot,
        incoming: moveFrame,
      );

      expect(afterMove.startFen, snapshot.startFen);
      expect(
        const MergeGameStateUpdateUseCase()(
          previous: afterMove,
          incoming: nextRound,
        ).startFen,
        isNull,
      );
    },
  );

  test("an offer's id follows the frame, as the offer does", () {
    // Every frame names the offer standing, so a frame without one says none
    // stands — the last offer's id must not outlive it, or an answer would
    // name an offer that is gone. A new offer brings an id of its own.
    final offered = _merge(
      previous: _live(),
      incoming: GameState(
        receivedAt: DateTime(2026, 10, 1, 19),
        status: .drawOffered,
        currentRoundNumber: 1,
        offerNickname: 'bob',
        offerId: 'o-1',
      ),
    );

    final declined = _merge(
      previous: offered,
      incoming: GameState(
        receivedAt: DateTime(2026, 10, 1, 19, 1),
        status: .inProgress,
        currentRoundNumber: 1,
      ),
    );

    final offeredAgain = _merge(
      previous: declined,
      incoming: GameState(
        receivedAt: DateTime(2026, 10, 1, 19, 2),
        status: .drawOffered,
        currentRoundNumber: 1,
        offerNickname: 'bob',
        offerId: 'o-2',
      ),
    );

    expect(offered.offerId, 'o-1');
    expect(declined.offerId, isNull);
    expect(offeredAgain.offerId, 'o-2');
  });

  test('a frame that omits the first-move deadline keeps it', () {
    // An evaluation frame says nothing about it; the ply count, not a
    // missing key, is what ends the countdown.
    final dueAt = DateTime(2026, 10, 1, 12, 0, 30);

    final merged = _merge(
      previous: _live().copyWith(
        firstMoveDueAt: dueAt,
        firstMoveWindow: const Duration(seconds: 30),
      ),
      incoming: GameState(
        receivedAt: DateTime(2026, 10, 1, 12, 0, 5),
        status: .started,
        currentRoundNumber: 1,
      ),
    );

    expect(merged.firstMoveDueAt, dueAt);
    expect(merged.firstMoveWindow, const Duration(seconds: 30));
  });

  test(
    'a new round counts down to its own first move, not the last one\'s',
    () {
      final merged = _merge(
        previous: _live().copyWith(
          firstMoveDueAt: DateTime(2026, 10, 1, 12, 0, 30),
        ),
        incoming: GameState(
          receivedAt: DateTime(2026, 10, 1, 12, 5),
          status: .started,
          currentRoundNumber: 2,
        ),
      );

      expect(merged.firstMoveDueAt, isNull);
    },
  );
}
