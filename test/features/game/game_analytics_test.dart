import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/analytics/game_analytics.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

final _blitz = Game.defaults().copyWith(
  timeLimit: .limited,
  time: const Duration(minutes: 3),
  timeIncrement: const Duration(seconds: 2),
  bet: Money.fromNum(10, isoCode: 'USDT'),
);

GameState _board({
  GameStatus? status = .inProgress,
  int plies = 0,
  bool isSpectator = false,
  GameSide? winner,
  Game? game,
}) => GameState(
  receivedAt: DateTime(2026, 12, 7),
  status: status,
  isSpectator: isSpectator,
  ownSide: isSpectator ? null : .white,
  winnerSide: winner,
  lobbyGame: game ?? _blitz,
  history: [
    for (final ply in Iterable<int>.generate(plies)) Move(number: ply + 1),
  ].lock,
);

/// The start and the finish of a player's game, for GA4's funnel (EG-871).
void main() {
  group('a start', () {
    test('is a fresh board going live, with its terms', () {
      final event = gameAnalyticsEventFor(
        previous: _board(status: .waitingForOpponent),
        next: _board(status: .started),
      );

      expect(event?.name, 'game_start');
      expect(event?.params, {
        'game_type': 'public',
        'variant': 'classic',
        'time_control': '3+2',
        'staked': 'yes',
      });
    });

    test('is the first frame of a page opened on a fresh board', () {
      expect(
        gameAnalyticsEventFor(previous: null, next: _board())?.name,
        'game_start',
      );
    });

    test('is the next round of a rematch', () {
      expect(
        gameAnalyticsEventFor(
          previous: _board(status: .resigned, plies: 30, winner: .white),
          next: _board(status: .started),
        )?.name,
        'game_start',
      );
    });

    test('is not a page reloaded in the middle of a game', () {
      expect(
        gameAnalyticsEventFor(previous: null, next: _board(plies: 12)),
        isNull,
      );
    });

    test('is not a draw offer on a board still without a move', () {
      expect(
        gameAnalyticsEventFor(
          previous: _board(),
          next: _board(status: .drawOffered),
        ),
        isNull,
      );
    });
  });

  group('a finish', () {
    test('says how it went for the player', () {
      String? resultOf(GameState next) =>
          gameAnalyticsEventFor(
                previous: _board(plies: 20),
                next: next,
              )?.params['result']
              as String?;

      expect(resultOf(_board(status: .resigned, winner: .white)), 'won');
      expect(resultOf(_board(status: .timedOut, winner: .black)), 'lost');
      expect(resultOf(_board(status: .drawn)), 'drawn');
      expect(resultOf(_board(status: .aborted)), 'aborted');
    });

    test('names a free, untimed game as one', () {
      final event = gameAnalyticsEventFor(
        previous: _board(plies: 20, game: Game.defaults()),
        next: _board(status: .finished, winner: .white, game: Game.defaults()),
      );

      expect(event?.name, 'game_finish');
      expect(event?.params['staked'], 'no');
      expect(event?.params['time_control'], 'unlimited');
    });

    test('is not a finished game opened from the history', () {
      expect(
        gameAnalyticsEventFor(
          previous: null,
          next: _board(status: .finished, winner: .white, plies: 40),
        ),
        isNull,
      );
      expect(
        gameAnalyticsEventFor(
          previous: _board(status: .finished, winner: .white, plies: 40),
          next: _board(status: .finished, winner: .white, plies: 40),
        ),
        isNull,
      );
    });
  });

  test('a spectator neither starts nor finishes anything', () {
    expect(
      gameAnalyticsEventFor(
        previous: _board(isSpectator: true, status: .waitingForOpponent),
        next: _board(isSpectator: true),
      ),
      isNull,
    );
    expect(
      gameAnalyticsEventFor(
        previous: _board(isSpectator: true, plies: 20),
        next: _board(isSpectator: true, status: .resigned, winner: .white),
      ),
      isNull,
    );
  });
}
