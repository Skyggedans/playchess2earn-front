import 'package:freezed_annotation/freezed_annotation.dart';

part 'geo_status.freezed.dart';

/// What this visitor's region is allowed to do.
enum GeoDecision {
  /// Everything, including real-money play.
  allowed,

  /// Free games and puzzles only — no stakes, no deposits.
  freePlayOnly,

  /// Nothing.
  blocked,
}

@freezed
abstract class GeoStatus with _$GeoStatus {
  const factory GeoStatus({
    required GeoDecision decision,

    /// ISO alpha-2, or null when the address could not be placed.
    String? countryCode,

    /// English display name, so the wall can say where it thinks you are.
    String? countryName,
    required bool freePlayAvailable,
  }) = _GeoStatus;
}

/// One entry of the published jurisdiction list.
@freezed
abstract class GeoCountry with _$GeoCountry {
  const factory GeoCountry({required String code, required String name}) =
      _GeoCountry;
}

@freezed
abstract class GeoJurisdictions with _$GeoJurisdictions {
  const factory GeoJurisdictions({
    required List<GeoCountry> allowed,
    required List<GeoCountry> freePlayOnly,
    required List<GeoCountry> blocked,

    /// True in denylist mode: anything not listed is allowed.
    required bool openByDefault,
  }) = _GeoJurisdictions;
}
