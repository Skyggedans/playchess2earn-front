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
  winnerSide: .white,
  whiteRatingDelta: 162,
  stakeAmount: _usdt('10'),
  rakeAmount: _usdt('0.50'),
  isSettled: true,
  disconnectGrace: const Duration(seconds: 20),
  settlementRakeBps: 500,
);

void main() {
  test('the result frame brings the settlement through', () {
    final merged = _merge(previous: _live(), incoming: _finished());

    expect(merged.status, GameStatus.forfeited);
    expect(merged.stakeAmount, _usdt('10'));
    expect(merged.rakeAmount, _usdt('0.50'));
    expect(merged.isSettled, isTrue);
  });

  test('a later frame cannot wipe what the game settled for', () {
    final settled = _merge(previous: _live(), incoming: _finished());

    // A rematch offer, for instance, says nothing about the finished game's
    // money — the result card is still on screen and must keep its numbers.
    final rematchOffer = GameState(
      id: 'g1',
      receivedAt: DateTime(2026, 8, 8, 12, 2),
      status: .forfeited,
      winnerSide: .white,
      rematchOffered: true,
    );

    final merged = _merge(previous: settled, incoming: rematchOffer);

    expect(merged.stakeAmount, _usdt('10'));
    expect(merged.rakeAmount, _usdt('0.50'));
    expect(merged.isSettled, isTrue);
    expect(merged.whiteRatingDelta, 162);
  });

  test('the grace window and rake rate survive a frame that omits them', () {
    final update = GameState(
      id: 'g1',
      receivedAt: DateTime(2026, 8, 8, 12, 1),
      status: .inProgress,
    );

    final merged = _merge(previous: _live(), incoming: update);

    expect(merged.disconnectGrace, const Duration(seconds: 20));
    expect(merged.settlementRakeBps, 500);
  });
}
