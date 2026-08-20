import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';
import 'package:playchess2earn/src/features/geo/domain/repositories/geo_repository.dart';

class GetGeoJurisdictionsUseCase {
  const GetGeoJurisdictionsUseCase({required this._geoRepository});

  final GeoRepository _geoRepository;

  Future<GeoJurisdictions> call() => _geoRepository.jurisdictions();
}
