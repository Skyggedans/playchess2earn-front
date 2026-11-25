import 'package:freezed_annotation/freezed_annotation.dart';

part 'network_mode.freezed.dart';
part 'network_mode.g.dart';

/// Wire model for `GET /crypto/network` (EG-852): `TESTNET`, `MAINNET` or
/// `OFF`, kept as a string so a mode the server grows later degrades to off.
@Freezed(copyWith: false, equal: false)
abstract class NetworkModeModel with _$NetworkModeModel {
  const factory NetworkModeModel({@Default('OFF') String mode}) =
      _NetworkModeModel;

  factory NetworkModeModel.fromJson(Map<String, dynamic> json) =>
      _$NetworkModeModelFromJson(json);
}
