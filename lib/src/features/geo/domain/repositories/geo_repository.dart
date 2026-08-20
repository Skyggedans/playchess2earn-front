import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';

abstract interface class GeoRepository {
  Future<GeoStatus> status();

  Future<GeoJurisdictions> jurisdictions();

  /// Records an address for a launch announcement. Never reports failure — see
  /// the endpoint, which always answers 204.
  Future<void> joinWaitlist(String email);
}
