// The geo feature's cross-feature surface.
//
// Money screens read [isRealMoneyAllowedProvider] from HERE, never from the
// feature's `application/` or `presentation/` directly.
export 'package:playchess2earn/src/features/geo/application/geo_provider.dart'
    show geoNoticeAckProvider, geoStatusProvider, isRealMoneyAllowedProvider;
export 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart'
    show GeoDecision, GeoStatus;
