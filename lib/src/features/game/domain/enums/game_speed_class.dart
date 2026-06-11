/// Speed buckets derived from a time control, by estimated game length.
///
/// Distinct from [GameSpeed]: this includes `classical` and omits the finer
/// `ultraBullet` split — it is the bucketing the lobby and create-game UI use.
enum GameSpeedClass {
  bullet,
  blitz,
  rapid,
  classical;

  /// Buckets a `base + increment` time control (minutes, seconds) by estimated
  /// total length.
  static GameSpeedClass fromTimeControl(int base, int inc) {
    final est = base * 60 + 40 * inc;

    if (est < 180) {
      return .bullet;
    }

    if (est < 480) {
      return .blitz;
    }

    if (est < 1500) {
      return .rapid;
    }

    return .classical;
  }
}
