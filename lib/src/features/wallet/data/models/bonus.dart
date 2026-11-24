// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'bonus.freezed.dart';
part 'bonus.g.dart';

/// One grant of `GET /bonuses` (EG-815). Times are epoch milliseconds; the
/// status is the back's word, kept as a string so a new one degrades.
@Freezed(copyWith: false, equal: false)
abstract class BonusGrantModel with _$BonusGrantModel {
  const factory BonusGrantModel({
    required int id,
    required double amountUsd,
    @Default(0) double wageringRequiredUsd,
    @Default(0) double wageredUsd,
    required String status,
    @Default('') String source,
    int? grantedAt,
    int? convertedAt,
    int? expiresAt,
  }) = _BonusGrantModel;

  factory BonusGrantModel.fromJson(Map<String, dynamic> json) =>
      _$BonusGrantModelFromJson(json);
}

/// Wire model for `GET /bonuses`.
@Freezed(copyWith: false, equal: false)
abstract class BonusBalanceModel with _$BonusBalanceModel {
  const factory BonusBalanceModel({
    @Default(0) double heldUsd,
    @Default(<BonusGrantModel>[]) List<BonusGrantModel> grants,
  }) = _BonusBalanceModel;

  factory BonusBalanceModel.fromJson(Map<String, dynamic> json) =>
      _$BonusBalanceModelFromJson(json);
}
