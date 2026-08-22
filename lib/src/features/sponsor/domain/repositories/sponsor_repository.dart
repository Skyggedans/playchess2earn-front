import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

abstract interface class SponsorRepository {
  /// The public brand page at [slug].
  Future<SponsorProfile> page(String slug);

  /// The public brand directory.
  Future<List<SponsorListing>> directory({int page});

  /// The partnership tiers, priced by the server.
  Future<List<SponsorPackage>> packages();
}
