import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Two APIs behind one repository: the public read side and the brand's own.
///
/// They are separate clients because they sit on different sides of the auth
/// line — one goes through the plain `dio` so a signed-out visitor can read a
/// brand page, the other through the authorized one.
class SponsorRepositoryImpl implements SponsorRepository {
  const SponsorRepositoryImpl({required this._api, required this._brandApi});

  final SponsorApi _api;
  final BrandApi _brandApi;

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

  @override
  Future<List<BrandSummary>> myBrands() async =>
      (await _brandApi.myBrands()).map(brandSummaryModelToEntity).toList();

  @override
  Future<Brand> brand(String slug) async =>
      brandModelToEntity(await _brandApi.brand(slug: slug));

  @override
  Future<Brand> register({
    required String name,
    required String category,
    String? legalName,
    String? about,
    String? website,
    String? headquarters,
  }) async => brandModelToEntity(
    await _brandApi.register(
      request: BrandCreateRequest(
        name: name,
        category: category,
        legalName: legalName,
        about: about,
        website: website,
        headquarters: headquarters,
      ),
    ),
  );

  @override
  Future<Brand> update(String slug, BrandEdit edit) async => brandModelToEntity(
    await _brandApi.update(
      slug: slug,
      request: BrandUpdateRequest(
        name: edit.name,
        legalName: edit.legalName,
        about: edit.about,
        category: edit.category,
        website: edit.website,
        headquarters: edit.headquarters,
        accent: edit.accent,
        perkCode: edit.perkCode,
        perkDescription: edit.perkDescription,
        perkValidUntil: edit.perkValidUntil?.millisecondsSinceEpoch,
      ),
    ),
  );

  @override
  Future<Brand> submitForReview(String slug) async =>
      brandModelToEntity(await _brandApi.submit(slug: slug));

  @override
  Future<BrandBudget> budget(String slug) async =>
      brandBudgetModelToEntity(await _brandApi.budget(slug: slug));

  @override
  Future<BrandDashboard> dashboard(String slug) async =>
      brandDashboardModelToEntity(await _brandApi.dashboard(slug: slug));

  @override
  Future<Brand> uploadLogo(String slug, List<int> bytes) async =>
      brandModelToEntity(await _brandApi.uploadLogo(slug: slug, file: bytes));
}
