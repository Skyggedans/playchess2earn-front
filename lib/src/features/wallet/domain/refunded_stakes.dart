import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// What came back to the player untouched: stakes unlocked from a game that
/// never took or paid anything.
///
/// The ledger unlocks a stake at every settlement, win and loss included — the
/// loss is then a second row — so an unlock on its own says nothing. It is a
/// refund only when the same game has no win and no loss beside it: a draw, a
/// board nobody joined, a cancelled game.
double refundedStakes(Iterable<WalletTransaction> transactions) {
  final decided = {
    for (final tx in transactions)
      if (tx.type == .gameWin || tx.type == .gameLoss) _referenceOf(tx),
  };

  return transactions
      .where((tx) => tx.type == .gameReserveRelease)
      .where((tx) => !decided.contains(_referenceOf(tx)))
      .fold(0, (total, tx) => total + tx.amount);
}

(String?, String?) _referenceOf(WalletTransaction tx) =>
    (tx.referenceType, tx.referenceId);
