import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class SponsorRepositoryImpl implements SponsorRepository {
  const SponsorRepositoryImpl({required this._api});

  final SponsorApi _api;

  @override
  Future<SponsorProfile> page(String slug) async =>
      sponsorProfileModelToEntity(await _api.page(slug: slug));

  @override
  Future<List<SponsorListing>> directory({int page = 0}) async =>
      (await _api.directory(
        page: page,
      )).map(sponsorListingModelToEntity).toList();

  @override
  Future<List<SponsorPackage>> packages() async =>
      (await _api.packages()).map(sponsorPackageModelToEntity).toList();
}
