import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// The wire's status set is the server's to grow; a value this build does
/// not know must not cost the frame it came on.
void main() {
  test('a rematch offer status is known', () {
    final model = StompGameStateModel.fromJson({
      'id': 'g1',
      's': 'OFFER_REMATCH',
    });

    expect(model.status, GameStateModelStatus.OFFER_REMATCH);
  });

  test('a status this build does not know reads as none', () {
    final model = StompGameStateModel.fromJson({
      'id': 'g1',
      's': 'SOMETHING_NEW',
      'rn': 2,
    });

    expect(model.status, isNull);
    expect(model.currentRoundNumber, 2);
  });

  test('the start position a snapshot names is read', () {
    final model = StompGameStateModel.fromJson({
      'id': 'g1',
      'f': 'bbqnnrkr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/BBQNNRKR w KQkq - 0 2',
      'sf': 'bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w KQkq - 0 1',
      'hm': 2,
    });

    expect(model.startFen, startsWith('bbqnnrkr/pppppppp/'));
    expect(model.fen, startsWith('bbqnnrkr/pppp1ppp/'));
  });

  test('a conclusion reason this build does not know reads as none', () {
    // The frame that ends a round on an ending added after this build has
    // to land all the same: losing it left the board live on a round the
    // server had already settled.
    final model = StompGameStateModel.fromJson({
      'id': 'g1',
      's': 'CANCEL',
      'cr': 'SOMETHING_NEW',
      'rn': 1,
    });

    expect(model.conclusionReason, isNull);
    expect(model.status, GameStateModelStatus.CANCEL);
  });

  test('a first move never made, and the deadline for it, reach the state', () {
    final state = stompGameStateModelToGameState(
      StompGameStateModel.fromJson({
        'id': 'g1',
        's': 'START',
        'cr': 'NO_FIRST_MOVE',
        'fmd': 1790000030000,
        'fmw': 30,
      }),
    );

    expect(state.conclusionReason, GameConclusionReason.noFirstMove);
    expect(
      state.firstMoveDueAt,
      DateTime.fromMillisecondsSinceEpoch(1790000030000),
    );
    expect(state.firstMoveWindow, const Duration(seconds: 30));
  });

  test('a flag drawn for want of mating material reaches the state', () {
    final state = stompGameStateModelToGameState(
      StompGameStateModel.fromJson({
        'id': 'g1',
        's': 'DRAW',
        'cr': 'TIMEOUT_INSUFFICIENT_MATERIAL',
      }),
    );

    expect(state.status, GameStatus.drawn);
    expect(
      state.conclusionReason,
      GameConclusionReason.timeoutInsufficientMaterial,
    );
  });

  test('a game lost to a lapsed capture reaches the state', () {
    final state = stompGameStateModelToGameState(
      StompGameStateModel.fromJson({
        'id': 'g1',
        's': 'FORFEIT',
        'cr': 'CAPTURE_LOST',
      }),
    );

    expect(state.status, GameStatus.forfeited);
    expect(state.conclusionReason, GameConclusionReason.captureLost);
  });

  test("a standing offer's id reaches the state", () {
    // The answer names it back; the server refuses one naming another offer.
    final state = stompGameStateModelToGameState(
      StompGameStateModel.fromJson({
        'id': 'g1',
        's': 'OFFER_DRAW',
        'on': 'bob',
        'oid': '4f0d6c1e-8b2a-4e6f-9a51-2c7d3b8e9f10',
      }),
    );

    expect(state.offerId, '4f0d6c1e-8b2a-4e6f-9a51-2c7d3b8e9f10');
  });
}
