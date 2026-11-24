import 'package:freezed_annotation/freezed_annotation.dart';

part 'bonus.freezed.dart';

/// Where one bonus stands.
enum BonusGrantStatus {
  /// Held: given, not yet withdrawable.
  active,

  /// Wagered through and credited to the available balance.
  converted,

  /// Voided unconverted at its expiry; nothing was taken back.
  expired,

  /// A status this build cannot read.
  unknown,
}

/// One bonus on the bonus balance — a promotion's cash prize (EG-815) — and
/// how far its wagering has come. While [BonusGrantStatus.active] it is not
/// available money: it is not staked, escrowed or withdrawable.
@Freezed(fromJson: false, toJson: false)
abstract class BonusGrant with _$BonusGrant {
  const factory BonusGrant({
    required int id,
    required double amountUsd,
    required double wageringRequiredUsd,
    required double wageredUsd,
    required BonusGrantStatus status,
    required String source,
    DateTime? grantedAt,
    DateTime? convertedAt,

    /// When a held grant is voided; null = never.
    DateTime? expiresAt,
  }) = _BonusGrant;

  const BonusGrant._();

  /// How far the wagering has come, 0..1; nothing to wager is all the way.
  double get wageringProgress => wageringRequiredUsd <= 0
      ? 1
      : (wageredUsd / wageringRequiredUsd).clamp(0, 1).toDouble();
}

/// The bonus balance: what is held, and each grant behind it.
@Freezed(fromJson: false, toJson: false)
abstract class BonusBalance with _$BonusBalance {
  const factory BonusBalance({
    required double heldUsd,
    required List<BonusGrant> grants,
  }) = _BonusBalance;
}
