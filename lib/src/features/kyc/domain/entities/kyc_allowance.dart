import 'package:freezed_annotation/freezed_annotation.dart';

part 'kyc_allowance.freezed.dart';

/// The no-verification allowance as the withdrawal quote states it.
@Freezed(fromJson: false, toJson: false)
abstract class KycAllowance with _$KycAllowance {
  const factory KycAllowance({
    required double usedUsd,
    required double allowanceUsd,
    required double remainingUsd,
  }) = _KycAllowance;

  const KycAllowance._();

  /// How full the allowance is, 0..1.
  double get usage =>
      allowanceUsd <= 0 ? 1 : (usedUsd / allowanceUsd).clamp(0.0, 1.0);
}
