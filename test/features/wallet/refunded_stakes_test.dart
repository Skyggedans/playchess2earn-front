import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/refunded_stakes.dart';

WalletTransaction _row(WalletTxType type, double amount, String game) =>
    WalletTransaction(
      type: type,
      amount: amount,
      balanceAfter: 0,
      referenceType: 'LobbyGame',
      referenceId: game,
    );

void main() {
  // The server settles a game by unlocking both stakes and then taking the
  // loser's, so a lost $10 game leaves "+10 unlocked" and "-10 lost". Summing
  // every unlock told the loser "Refunded to you +$10" (EG-721).
  test('a stake unlocked on the way to a loss is not a refund', () {
    final refunded = refundedStakes([
      _row(.gameReserve, -10, 'lost'),
      _row(.gameReserveRelease, 10, 'lost'),
      _row(.gameLoss, -10, 'lost'),
    ]);

    expect(refunded, 0);
  });

  test('a stake unlocked on the way to a win is not a refund either', () {
    final refunded = refundedStakes([
      _row(.gameReserve, -10, 'won'),
      _row(.gameReserveRelease, 10, 'won'),
      _row(.gameWin, 9.5, 'won'),
    ]);

    expect(refunded, 0);
  });

  test('a stake that came back from a draw or a cancelled board is', () {
    final refunded = refundedStakes([
      _row(.gameReserve, -10, 'lost'),
      _row(.gameReserveRelease, 10, 'lost'),
      _row(.gameLoss, -10, 'lost'),
      _row(.gameReserve, -5, 'drawn'),
      _row(.gameReserveRelease, 5, 'drawn'),
      _row(.gameReserve, -2, 'cancelled'),
      _row(.gameReserveRelease, 2, 'cancelled'),
    ]);

    expect(refunded, 7);
  });
}
