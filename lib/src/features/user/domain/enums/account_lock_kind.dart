/// What an account lock leaves the player (EG-782). Both kinds refuse play,
/// deposits, stakes and tournament entry; they differ only in the wallet.
enum AccountLockKind {
  /// An investigation or fair-play review: the wallet history stays readable
  /// and the player may withdraw what is left.
  freeze,

  /// Fraud: no wallet history and no withdrawal.
  ban,
}

/// Maps the backend wire value (`FREEZE`/`BAN`) to the enum. Null for a server
/// that predates the kind, or a kind this client does not know — the lockout
/// then reads as it did before kinds existed.
AccountLockKind? decodeAccountLockKind(String? wire) => switch (wire) {
  'FREEZE' => .freeze,
  'BAN' => .ban,
  _ => null,
};
