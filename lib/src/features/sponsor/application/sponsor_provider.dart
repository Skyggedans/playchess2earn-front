import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_sponsor_directory_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_sponsor_packages_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_sponsor_page_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sponsor_provider.g.dart';

/// The plain `dio`, not the authorized one: a brand page is a public marketing
/// surface and has to render for a signed-out visitor.
@riverpod
SponsorRepository sponsorRepository(Ref ref) => SponsorRepositoryImpl(
  api: SponsorApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetSponsorPageUseCase getSponsorPageUseCase(Ref ref) =>
    GetSponsorPageUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetSponsorDirectoryUseCase getSponsorDirectoryUseCase(Ref ref) =>
    GetSponsorDirectoryUseCase(repository: ref.read(sponsorRepositoryProvider));

@riverpod
GetSponsorPackagesUseCase getSponsorPackagesUseCase(Ref ref) =>
    GetSponsorPackagesUseCase(repository: ref.read(sponsorRepositoryProvider));

/// One brand's public page.
@riverpod
Future<SponsorProfile> sponsorPage(Ref ref, String slug) =>
    ref.read(getSponsorPageUseCaseProvider)(slug);

/// The public brand directory.
@riverpod
Future<List<SponsorListing>> sponsorDirectory(Ref ref) =>
    ref.read(getSponsorDirectoryUseCaseProvider)();

/// The partnership tiers.
///
/// Server-driven rather than hardcoded here: the server has to price a purchase
/// anyway, and — more to the point — it is the server that decides which tier
/// is self-serve. A client-side list of "which tier is real" would disagree
/// with it the day a feature ships.
@riverpod
Future<List<SponsorPackage>> sponsorPackages(Ref ref) =>
    ref.read(getSponsorPackagesUseCaseProvider)();
