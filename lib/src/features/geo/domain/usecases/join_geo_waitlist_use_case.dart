import 'package:playchess2earn/src/features/geo/domain/repositories/geo_repository.dart';

class JoinGeoWaitlistUseCase {
  const JoinGeoWaitlistUseCase({required this._geoRepository});

  final GeoRepository _geoRepository;

  Future<void> call(String email) => _geoRepository.joinWaitlist(email);
}
