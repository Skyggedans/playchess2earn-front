import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/geo/data/models/geo.dart';
import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';

import 'geo_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<GeoStatusModel, GeoStatus>(
    fields: [Field('decision', custom: GeoMapper.decision)],
  ),
  MapType<GeoCountryModel, GeoCountry>(),
  MapType<GeoJurisdictionsModel, GeoJurisdictions>(),
])
class GeoMapper extends $GeoMapper {
  const GeoMapper();

  /// An unrecognised decision reads as [GeoDecision.allowed].
  ///
  /// The wall must never appear because the server grew a value this build does
  /// not know: an old client would then lock itself out of a product that is
  /// working for everyone else.
  static GeoDecision decision(GeoStatusModel model) => switch (model.decision) {
    'BLOCKED' => .blocked,
    'FREE_PLAY_ONLY' => .freePlayOnly,
    _ => .allowed,
  };
}
