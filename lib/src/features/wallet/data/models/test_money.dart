import 'package:freezed_annotation/freezed_annotation.dart';

part 'test_money.freezed.dart';
part 'test_money.g.dart';

/// `POST /admin/test-money/credit`: test money for the stand (EG-709).
@Freezed(copyWith: false, equal: false)
abstract class TestMoneyCreditRequestModel with _$TestMoneyCreditRequestModel {
  const factory TestMoneyCreditRequestModel({
    required String nickname,
    required double amountUsd,
  }) = _TestMoneyCreditRequestModel;

  factory TestMoneyCreditRequestModel.fromJson(Map<String, dynamic> json) =>
      _$TestMoneyCreditRequestModelFromJson(json);
}

/// The credited account's balance after the credit.
@Freezed(copyWith: false, equal: false)
abstract class TestMoneyBalanceModel with _$TestMoneyBalanceModel {
  const factory TestMoneyBalanceModel({
    required String nickname,
    required double availableUsd,
    required double pendingUsd,
  }) = _TestMoneyBalanceModel;

  factory TestMoneyBalanceModel.fromJson(Map<String, dynamic> json) =>
      _$TestMoneyBalanceModelFromJson(json);
}
