import 'package:freezed_annotation/freezed_annotation.dart';

part 'geo.freezed.dart';
part 'geo.g.dart';

GeoStatusModel deserializeGeoStatusModel(Map<String, dynamic> json) =>
    GeoStatusModel.fromJson(json);

GeoJurisdictionsModel deserializeGeoJurisdictionsModel(
  Map<String, dynamic> json,
) => GeoJurisdictionsModel.fromJson(json);

Map<String, dynamic> serializeGeoNotifyRequest(GeoNotifyRequest value) =>
    value.toJson();

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class GeoStatusModel with _$GeoStatusModel {
  const factory GeoStatusModel({
    required String decision,
    String? countryCode,
    String? countryName,
    required bool freePlayAvailable,
  }) = _GeoStatusModel;

  factory GeoStatusModel.fromJson(Map<String, dynamic> json) =>
      _$GeoStatusModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class GeoCountryModel with _$GeoCountryModel {
  const factory GeoCountryModel({required String code, required String name}) =
      _GeoCountryModel;

  factory GeoCountryModel.fromJson(Map<String, dynamic> json) =>
      _$GeoCountryModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class GeoJurisdictionsModel with _$GeoJurisdictionsModel {
  const factory GeoJurisdictionsModel({
    required List<GeoCountryModel> allowed,
    required List<GeoCountryModel> freePlayOnly,
    required List<GeoCountryModel> blocked,
    required bool openByDefault,
  }) = _GeoJurisdictionsModel;

  factory GeoJurisdictionsModel.fromJson(Map<String, dynamic> json) =>
      _$GeoJurisdictionsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class GeoNotifyRequest with _$GeoNotifyRequest {
  const factory GeoNotifyRequest({required String email}) = _GeoNotifyRequest;
}
