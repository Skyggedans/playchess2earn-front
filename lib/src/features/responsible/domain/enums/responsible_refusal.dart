/// A refusal the player's own responsible-play settings produced.
///
/// These are the five codes `ApiErrorCode` reserves for this feature. They share
/// their HTTP statuses with refusals that mean something else entirely, so the
/// code in the body is the only thing that tells them apart — and each one is a
/// different sentence to the person reading it.
enum ResponsibleRefusal {
  depositLimit('RG_DEPOSIT_LIMIT'),
  stakeLimit('RG_STAKE_LIMIT'),
  lossLimit('RG_LOSS_LIMIT'),
  timeoutActive('RG_TIMEOUT_ACTIVE'),
  selfExcluded('RG_SELF_EXCLUDED');

  const ResponsibleRefusal(this.code);

  /// The exact string the server sends. Kept on the value rather than in a map,
  /// so adding a value without its wire code cannot compile.
  final String code;

  /// The refusal the server named, or null for anything else.
  static ResponsibleRefusal? fromCode(String? code) {
    if (code == null) return null;

    for (final value in values) {
      if (value.code == code) return value;
    }

    return null;
  }
}
