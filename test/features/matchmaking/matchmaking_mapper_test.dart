import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/data/mappers/matchmaking_mapper.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModelSideSelection, GameModelTimeLimit, GameModelVariant;

void main() {
  group('the search a draft asks for', () {
    test('carries the terms the player composed in the create-game form', () {
      // The draft is the contract between the form and the queue: re-deriving
      // the terms anywhere else is how the two drift apart.
      final draft = Game.smartDefaults().copyWith(
        bet: Money.fromNum(25, isoCode: 'USDT'),
        variant: .crazyHouse,
        timeLimit: .limited,
        time: const Duration(minutes: 3),
        timeIncrement: const Duration(seconds: 2),
        side: .white,
        recordable: true,
      );

      final request = gameToMatchmakingSearchRequest(draft);

      expect(request.bet, 25);
      expect(request.variant, GameModelVariant.CRAZY_HOUSE);
      expect(request.timeLimit, GameModelTimeLimit.LIMITED);
      expect(request.side, GameModelSideSelection.WHITE);
      expect(request.time, const Duration(minutes: 3).inMilliseconds);
      expect(request.timeIncrement, const Duration(seconds: 2).inMilliseconds);
      expect(request.recordable, isTrue);
    });
  });

  group('the state the server sends back', () {
    test('turns the offer deadline into a wall-clock instant', () {
      // The bar counts down to the server's instant, not to a duration the
      // client started measuring when the frame happened to arrive.
      final state = matchmakingStateModelToEntity(
        _proposed(expiresAt: 1735689608000),
      );

      expect(
        state.pairing?.expiresAt,
        DateTime.fromMillisecondsSinceEpoch(1735689608000),
      );
    });

    test('quotes the payout the settlement will actually pay', () {
      final state = matchmakingStateModelToEntity(_proposed());

      expect(state.pairing?.bet.amount.toDecimal().toDouble(), 10);
      expect(state.pairing?.payout.amount.toDecimal().toDouble(), 19.5);
    });

    test('keeps who has confirmed and who has not', () {
      final state = matchmakingStateModelToEntity(_proposed(youAccepted: true));

      expect(state.phase, MatchmakingPhase.proposed);
      expect(state.pairing?.youAccepted, isTrue);
      expect(state.pairing?.opponentAccepted, isFalse);
    });

    test('leaves the average wait absent when the pool has never paired', () {
      // A fabricated wait is worse than none: a player times their patience by
      // it, so the screen has to be able to tell "unknown" from "instant".
      final state = matchmakingStateModelToEntity(
        MatchmakingStateModel.fromJson(const {
          'phase': 'SEARCHING',
          'pool': {'searching': 1},
        }),
      );

      expect(state.pool?.searching, 1);
      expect(state.pool?.averageWait, isNull);
    });

    test('reads the average wait as a duration when there is one', () {
      final state = matchmakingStateModelToEntity(
        MatchmakingStateModel.fromJson(const {
          'phase': 'SEARCHING',
          'pool': {'searching': 4, 'averageWaitSeconds': 12},
        }),
      );

      expect(state.pool?.averageWait, const Duration(seconds: 12));
    });

    test('a phase this build predates decodes instead of throwing', () {
      // A shipped client meeting a newer server should fall back to "not
      // searching", not crash on the payload and strand the player.
      final state = matchmakingStateModelToEntity(
        MatchmakingStateModel.fromJson(const {'phase': 'SOMETHING_NEW'}),
      );

      expect(state.phase, MatchmakingPhase.unknown);
      expect(state.phase.isActive, isFalse);
    });

    test('a matched state carries the game to open', () {
      final state = matchmakingStateModelToEntity(
        MatchmakingStateModel.fromJson(const {
          'phase': 'MATCHED',
          'gameId': 'g4me',
        }),
      );

      expect(state.phase, MatchmakingPhase.matched);
      expect(state.gameId, 'g4me');
    });
  });
}

MatchmakingStateModel _proposed({
  int expiresAt = 1735689608000,
  bool youAccepted = false,
}) => MatchmakingStateModel.fromJson({
  'phase': 'PROPOSED',
  'criteria': const {
    'bet': 10.0,
    'variant': 'CLASSIC',
    'timeLimit': 'LIMITED',
    'side': 'RANDOM',
    'time': 600000,
    'timeIncrement': 1000,
    'recordable': false,
  },
  'pairing': {
    'id': 'p1',
    'opponent': const {
      'id': 2,
      'email': 'qwerty56@example.com',
      'nickname': 'qwerty56',
    },
    'opponentRating': 1269,
    'yourRating': 1486,
    'bet': 10.0,
    'payout': 19.5,
    'expiresAt': expiresAt,
    'youAccepted': youAccepted,
    'opponentAccepted': false,
  },
});
