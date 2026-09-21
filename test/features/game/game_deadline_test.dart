// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';

final _now = DateTime(2026, 8, 8, 12);

GameState _state({
  required Duration ownClock,
  Duration? grace,
  bool isMyMove = true,
  GameTimeLimit timeLimit = GameTimeLimit.limited,
}) => GameState(
  id: 'g1',
  receivedAt: _now,
  timersUpdatedAt: _now,
  ownSide: .white,
  currentSide: isMyMove ? .white : .black,
  whitePlayerTime: ownClock,
  blackPlayerTime: const Duration(minutes: 5),
  disconnectGrace: grace,
  status: .inProgress,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: timeLimit,
    bet: Money.fromNum(10, isoCode: 'USDT'),
  ),
);

void main() {
  test('GR-PRES-02: nothing counts down while the player is connected', () {
    final deadline = gameDeadline(
      gameState: _state(ownClock: const Duration(minutes: 5)),
      offlineSince: null,
    );

    expect(deadline, isNull);
  });

  test(
    'GR-PRES-01: the grace window binds when it ends before the flag falls',
    () {
      final deadline = gameDeadline(
        gameState: _state(
          ownClock: const Duration(minutes: 5),
          grace: const Duration(seconds: 60),
        ),
        offlineSince: _now,
      );

      expect(deadline!.isGraceWindow, isTrue);
      expect(deadline.at, _now.add(const Duration(seconds: 60)));
    },
  );

  test('GR-PRES-03: a short clock beats the grace window', () {
    final deadline = gameDeadline(
      gameState: _state(
        ownClock: const Duration(seconds: 20),
        grace: const Duration(seconds: 60),
      ),
      offlineSince: _now,
    );

    expect(deadline!.isGraceWindow, isFalse);
    expect(deadline.at, _now.add(const Duration(seconds: 20)));
  });

  test("the opponent's clock is not this player's deadline", () {
    final deadline = gameDeadline(
      gameState: _state(
        ownClock: const Duration(seconds: 20),
        grace: const Duration(seconds: 60),
        isMyMove: false,
      ),
      offlineSince: _now,
    );

    expect(deadline!.isGraceWindow, isTrue);
  });

  test('an unlimited game with no grace window has no deadline', () {
    final deadline = gameDeadline(
      gameState: _state(
        ownClock: const Duration(minutes: 5),
        timeLimit: .unlimited,
      ),
      offlineSince: _now,
    );

    expect(deadline, isNull);
  });

  test('the ring drains from full to empty across the window', () {
    final deadline = gameDeadline(
      gameState: _state(
        ownClock: const Duration(minutes: 5),
        grace: const Duration(seconds: 60),
      ),
      offlineSince: _now,
    )!;

    expect(deadline.fractionLeft(_now), 1.0);
    expect(deadline.fractionLeft(_now.add(const Duration(seconds: 30))), 0.5);
    expect(deadline.fractionLeft(_now.add(const Duration(seconds: 90))), 0.0);
    expect(
      deadline.remaining(_now.add(const Duration(seconds: 90))),
      Duration.zero,
    );
  });

  test('countdowns read as the game clocks do', () {
    expect(formatCountdown(const Duration(seconds: 42)), '0:42');
    expect(formatCountdown(const Duration(minutes: 3, seconds: 5)), '3:05');
    expect(
      formatCountdown(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
    expect(formatCountdown(const Duration(seconds: -5)), '0:00');
  });
}
