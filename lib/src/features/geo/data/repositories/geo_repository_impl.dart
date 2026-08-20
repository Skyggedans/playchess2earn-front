import 'package:playchess2earn/src/features/geo/data/api/geo_api.dart';
import 'package:playchess2earn/src/features/geo/data/mappers/geo_mapper.dart';
import 'package:playchess2earn/src/features/geo/data/models/geo.dart';
import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';
import 'package:playchess2earn/src/features/geo/domain/repositories/geo_repository.dart';

class GeoRepositoryImpl implements GeoRepository {
  const GeoRepositoryImpl(this._geoApi, this._mapper);

  final GeoApi _geoApi;
  final GeoMapper _mapper;

  /// How long the wall is allowed to keep the app waiting.
  ///
  /// The gate treats "still resolving" as allowed, so a slow answer means the
  /// app renders and the wall drops in afterwards. Capping it keeps that
  /// window short — a wall that appears ten seconds into a session reads as a
  /// glitch, not a policy.
  static const _statusTimeout = Duration(seconds: 4);

  @override
  Future<GeoStatus> status() async =>
      _mapper.convert<GeoStatusModel, GeoStatus>(
        await _geoApi.status().timeout(_statusTimeout),
      );

  @override
  Future<GeoJurisdictions> jurisdictions() async =>
      _mapper.convert<GeoJurisdictionsModel, GeoJurisdictions>(
        await _geoApi.jurisdictions(),
      );

  @override
  Future<void> joinWaitlist(String email) =>
      _geoApi.notify(request: GeoNotifyRequest(email: email));
}
